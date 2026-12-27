import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'log_parser.dart';
import 'models.dart';
import 'notifications.dart';
import 'parser.dart';
import 'seed_data.dart';

enum LogState { none, onTime, done, late, missed }

/// All app data, kept in one JSON file on the phone.
class AppState extends ChangeNotifier {
  List<Task> tasks = [];
  List<Course> courses = [];
  List<ClassSlot> slots = [];
  Set<String> surprises = {}; // "courseId|weekStartKey"
  Map<String, List<JournalBlock>> journal = {};
  List<Manifestation> manifests = [];
  Map<String, String> vocab = {};
  Settings settings = Settings();
  List<RoutineBlock> routine = [];
  Map<String, DsaDay> dsa = {};
  List<LogItem> logItems = [];
  Map<String, Map<String, LogValue>> logs = {};
  Map<String, Reflection> reflections = {};

  File? _file;
  Timer? _saveTimer;
  Timer? _syncTimer;
  bool loaded = false;

  // ---------- persistence ----------

  Future<void> load() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      _file = File('${dir.path}/dincharya.json');
      if (await _file!.exists()) {
        final raw = await _file!.readAsString();
        if (raw.trim().isNotEmpty) fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('load failed: $e');
    }
    loaded = true;
    if (applySeeds(clockNow())) {
      touch();
    } else {
      notifyListeners();
      _scheduleSync();
    }
  }

  Map<String, dynamic> toJson() => {
        'version': 1,
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'courses': courses.map((e) => e.toJson()).toList(),
        'slots': slots.map((e) => e.toJson()).toList(),
        'surprises': surprises.toList(),
        'journal': journal.map((k, v) => MapEntry(k, v.map((e) => e.toJson()).toList())),
        'manifests': manifests.map((e) => e.toJson()).toList(),
        'vocab': vocab,
        'settings': settings.toJson(),
        'routine': routine.map((e) => e.toJson()).toList(),
        'dsa': dsa.map((k, v) => MapEntry(k, v.toJson())),
        'logItems': logItems.map((e) => e.toJson()).toList(),
        'logs': logs.map((k, v) => MapEntry(k, v.map((i, x) => MapEntry(i, x.toJson())))),
        'reflections': reflections.map((k, v) => MapEntry(k, v.toJson())),
      };

  void fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> list(String k) =>
        ((j[k] ?? []) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    tasks = list('tasks').map(Task.fromJson).toList();
    courses = list('courses').map(Course.fromJson).toList();
    slots = list('slots').map(ClassSlot.fromJson).toList();
    surprises = ((j['surprises'] ?? []) as List).map((e) => e.toString()).toSet();
    journal = {};
    final jj = j['journal'];
    if (jj is Map) {
      jj.forEach((k, v) {
        journal[k.toString()] = (v as List)
            .map((e) => JournalBlock.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      });
    }
    manifests = list('manifests').map(Manifestation.fromJson).toList();
    vocab = {};
    final vv = j['vocab'];
    if (vv is Map) vv.forEach((k, v) => vocab[k.toString()] = v.toString());
    final ss = j['settings'];
    settings = ss is Map ? Settings.fromJson(Map<String, dynamic>.from(ss)) : Settings();
    routine = list('routine').map(RoutineBlock.fromJson).toList();
    dsa = {};
    final dd = j['dsa'];
    if (dd is Map) {
      dd.forEach((k, v) => dsa[k.toString()] = DsaDay.fromJson(Map<String, dynamic>.from(v as Map)));
    }
    logItems = list('logItems').map(LogItem.fromJson).toList();
    logs = {};
    final ll = j['logs'];
    if (ll is Map) {
      ll.forEach((k, v) {
        final day = <String, LogValue>{};
        (v as Map).forEach((i, x) => day[i.toString()] = LogValue.fromJson(Map<String, dynamic>.from(x as Map)));
        logs[k.toString()] = day;
      });
    }
    reflections = {};
    final rr = j['reflections'];
    if (rr is Map) {
      rr.forEach((k, v) => reflections[k.toString()] = Reflection.fromJson(Map<String, dynamic>.from(v as Map)));
    }
  }

  // ---------- one-time setup ----------

  /// Adds the daily list rows and your 3-2 semester once. Returns true if anything changed.
  bool applySeeds(DateTime now) {
    var changed = false;
    if (!settings.seeds.contains('logitems-v1')) {
      if (logItems.isEmpty) logItems = defaultLogItems();
      settings.seeds.add('logitems-v1');
      changed = true;
    }
    if (!settings.seeds.contains(sem32Id)) {
      _seedSem32(now);
      settings.seeds.add(sem32Id);
      changed = true;
    }
    return changed;
  }

  Course? _matchCourse(SeedCourse sc) {
    final names = {sc.name.toLowerCase(), sc.abbrs.first.toLowerCase()};
    for (final c in courses) {
      if (names.contains(c.name.trim().toLowerCase())) return c;
      if (c.abbrs.any((a) => names.contains(a.trim().toLowerCase()))) return c;
    }
    return null;
  }

  void _seedSem32(DateTime now) {
    // Last semester's classes stop the day before 3-2 starts.
    for (final sl in slots) {
      if (sl.from == null && sl.until == null) sl.until = previousClassesUntil;
    }
    final ids = <String, String>{};
    for (final sc in sem32Courses) {
      var c = _matchCourse(sc);
      if (c == null) {
        c = Course(id: newId(), name: sc.name, abbrs: [...sc.abbrs], colorIdx: sc.color);
        courses.add(c);
      } else {
        for (final a in sc.abbrs) {
          if (!c.abbrs.any((x) => x.toLowerCase() == a.toLowerCase())) c.abbrs.add(a);
        }
      }
      ids[sc.key] = c.id;
    }
    for (final ss in sem32Slots) {
      final cid = ids[ss.course]!;
      final dup = slots.any((x) =>
          x.courseId == cid && x.weekday == ss.weekday && x.startMin == ss.start && x.from == sem32ClassesFrom);
      if (dup) continue;
      slots.add(ClassSlot(
        id: newId(),
        courseId: cid,
        weekday: ss.weekday,
        startMin: ss.start,
        endMin: ss.end,
        kind: ss.kind,
        from: sem32ClassesFrom,
        until: sem32ClassesUntil,
      ));
    }
    for (final b in sem32Breaks) {
      if (!settings.classBreaks.any((x) => x.from == b[0] && x.until == b[1])) {
        settings.classBreaks.add(DateSpan(from: b[0], until: b[1], label: b[2]));
      }
    }
    if (routine.isEmpty) {
      for (final b in sem32Routine) {
        routine.add(RoutineBlock(
          id: newId(),
          weekday: b.weekday,
          startMin: b.start,
          endMin: b.end,
          kind: b.kind,
          title: b.title,
          note: b.note,
          remind: b.remind,
          tag: b.tag,
        ));
      }
      settings.routineFrom = sem32RoutineFrom;
      settings.routineUntil = sem32RoutineUntil;
    }
    for (final e in sem32Exams) {
      final cid = ids[e.course]!;
      if (tasks.any((t) => t.date == e.date && t.courseId == cid && t.cat == e.cat)) continue;
      final c = courseById(cid)!;
      final t = Task(
        id: newId(),
        title: '${c.short} ${e.cat.label}',
        date: e.date,
        startMin: e.start,
        durationMin: e.minutes,
        cat: e.cat,
        courseId: cid,
        note: examNote,
        remindMin: e.start - 60 < 0 ? 0 : e.start - 60,
      );
      tasks.add(t);
      _addPrep(t);
    }
    final today = dkey(now);
    for (final st in sleepShift) {
      if (st.date.compareTo(today) < 0) continue;
      if (tasks.any((t) => t.date == st.date && t.title == st.title)) continue;
      tasks.add(Task(
        id: newId(),
        title: st.title,
        date: st.date,
        startMin: st.start,
        durationMin: 15,
        cat: st.title.startsWith('Registration') || st.title.startsWith('Classes') ? Cat.study : Cat.health,
        remindMin: st.remind,
        note: st.note,
      ));
    }
  }

  /// Call after any change: refreshes the UI, saves, and re-plans reminders.
  void touch() {
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), _save);
    _scheduleSync();
  }

  Future<void> _save() async {
    final f = _file;
    if (f == null) return;
    try {
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(jsonEncode(toJson()), flush: true);
      await tmp.rename(f.path);
    } catch (e) {
      debugPrint('save failed: $e');
    }
  }

  String exportJson() => const JsonEncoder.withIndent(' ').convert(toJson());

  bool importJson(String raw) {
    try {
      final j = jsonDecode(raw);
      if (j is! Map || j['tasks'] is! List) return false;
      fromJson(Map<String, dynamic>.from(j));
      touch();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _scheduleSync() {
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(seconds: 2), () {
      Notifier.sync(
        upcomingReminders(clockNow()),
        dailyReviewMin: settings.reviewOn ? settings.reviewMin : null,
      );
    });
  }

  // ---------- courses & timetable ----------

  Course? courseById(String? id) {
    if (id == null) return null;
    for (final c in courses) {
      if (c.id == id) return c;
    }
    return null;
  }

  void saveCourse(Course c) {
    final i = courses.indexWhere((e) => e.id == c.id);
    if (i >= 0) {
      courses[i] = c;
    } else {
      courses.add(c);
    }
    touch();
  }

  void deleteCourse(String id) {
    courses.removeWhere((c) => c.id == id);
    slots.removeWhere((s) => s.courseId == id);
    surprises.removeWhere((s) => s.startsWith('$id|'));
    for (final t in tasks) {
      if (t.courseId == id) t.courseId = null;
    }
    touch();
  }

  void saveSlot(ClassSlot s) {
    final i = slots.indexWhere((e) => e.id == s.id);
    if (i >= 0) {
      slots[i] = s;
    } else {
      slots.add(s);
    }
    touch();
  }

  void deleteSlot(String id) {
    slots.removeWhere((s) => s.id == id);
    touch();
  }

  DateSpan? breakOn(DateTime d) {
    final key = dkey(d);
    for (final b in settings.classBreaks) {
      if (b.contains(key)) return b;
    }
    return null;
  }

  List<ClassSlot> classesOn(DateTime d) {
    final key = dkey(d);
    if (breakOn(d) != null) return [];
    final out = slots
        .where((s) => s.weekday == d.weekday && s.runsOn(key) && courseById(s.courseId) != null)
        .toList();
    out.sort((a, b) => a.startMin.compareTo(b.startMin));
    return out;
  }

  String _sKey(String courseId, DateTime d) => '$courseId|${dkey(weekStart(d))}';
  bool isSurprise(String courseId, DateTime d) => surprises.contains(_sKey(courseId, d));

  void setSurprise(String courseId, DateTime d, bool on) {
    if (on) {
      surprises.add(_sKey(courseId, d));
    } else {
      surprises.remove(_sKey(courseId, d));
    }
    touch();
  }

  // ---------- tasks ----------

  List<Task> tasksOn(String key) {
    final out = tasks.where((t) => t.date == key).toList();
    out.sort((a, b) {
      final x = a.startMin ?? 100000;
      final y = b.startMin ?? 100000;
      if (x != y) return x.compareTo(y);
      return a.title.compareTo(b.title);
    });
    return out;
  }

  Task? taskById(String? id) {
    if (id == null) return null;
    for (final t in tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  int? defaultReminder(Task t) {
    if (t.startMin == null) return null;
    final r = t.startMin! - settings.taskLeadMin;
    return r < 0 ? 0 : r;
  }

  void addTask(Task t, {bool withPrep = true}) {
    tasks.add(t);
    if (withPrep && t.cat.isExam) _addPrep(t);
    touch();
  }

  void updateTask(Task t, {String? oldDate, Cat? oldCat}) {
    final i = tasks.indexWhere((e) => e.id == t.id);
    if (i < 0) return;
    tasks[i] = t;
    if ((oldDate != null && oldDate != t.date) || (oldCat != null && oldCat != t.cat)) {
      tasks.removeWhere((e) => e.linkedTo == t.id && e.status == TaskStatus.none);
      if (t.cat.isExam) _addPrep(t);
    }
    touch();
  }

  void deleteTask(String id) {
    tasks.removeWhere((e) => e.id == id || (e.linkedTo == id && e.status == TaskStatus.none));
    touch();
  }

  void setStatus(Task t, TaskStatus s) {
    t.status = t.status == s ? TaskStatus.none : s;
    touch();
  }

  /// A quiz, test, exam or assignment gets a study task some days earlier, with a reminder.
  void _addPrep(Task exam) {
    final lead = settings.leadDays[exam.cat.name] ?? 7;
    if (lead <= 0) return;
    final today = dateOnly(clockNow());
    final examDay = parseKey(exam.date);
    var d = addDays(examDay, -lead);
    if (d.isBefore(today)) d = today;
    if (!d.isBefore(examDay)) return;
    final verb = exam.cat == Cat.assignment ? 'Start' : 'Study for';
    tasks.add(Task(
      id: newId(),
      title: '$verb ${exam.title}',
      date: dkey(d),
      cat: Cat.study,
      courseId: exam.courseId,
      remindMin: settings.studyReminderMin,
      linkedTo: exam.id,
      note: '${exam.cat.label} on ${fmtDate(examDay)}',
    ));
  }

  /// "Add this task on other days": copies it, unmarked, to each chosen day.
  void copyToDays(Task t, List<DateTime> days) {
    for (final d in days) {
      final c = t.copy()
        ..id = newId()
        ..date = dkey(d)
        ..status = TaskStatus.none
        ..reviewed = false
        ..linkedTo = null
        ..origin = t.id;
      tasks.add(c);
    }
    t.reviewed = true;
    touch();
  }

  void markReviewed(Iterable<Task> ts) {
    for (final t in ts) {
      t.reviewed = true;
    }
    touch();
  }

  /// Tasks that were not ticked and have not been looked at in the evening review.
  List<Task> pendingReview(DateTime now) {
    final today = dkey(now);
    final floor = dkey(addDays(now, -7));
    final nowMin = now.hour * 60 + now.minute;
    final out = tasks.where((t) {
      if (t.reviewed || t.status == TaskStatus.done) return false;
      if (t.date.compareTo(today) < 0) return t.date.compareTo(floor) >= 0;
      if (t.date == today) return nowMin >= settings.reviewMin;
      return false;
    }).toList();
    out.sort((a, b) => a.date.compareTo(b.date));
    return out;
  }

  /// 0..1 for the day, or null when the day has no tasks. Tick = 1, ~ = 0.5, cross = 0.
  double? dayScore(String key) {
    var n = 0;
    var sum = 0.0;
    for (final t in tasks) {
      if (t.date != key) continue;
      n++;
      sum += statusScore(t.status);
    }
    return n == 0 ? null : sum / n;
  }

  int dayCount(String key) => tasks.where((t) => t.date == key).length;

  // ---------- voice drafts ----------

  /// Saves drafts from the voice sheet. Returns a short summary line.
  String commitDrafts(List<Draft> drafts) => commitSmart(drafts, const [], null);

  /// Saves tasks, daily-list values and a DSA entry from the voice sheet.
  String commitSmart(List<Draft> drafts, List<LogDraft> logDrafts, DsaDraft? dsaDraft) {
    final parts = <String>[];
    for (final l in logDrafts) {
      final day = logs.putIfAbsent(l.date, () => {});
      final old = day[l.itemId] ?? LogValue();
      day[l.itemId] = LogValue(
        t: l.value.t ?? old.t,
        m: l.value.m ?? old.m,
        n: l.value.n ?? old.n,
        yes: l.value.yes ?? old.yes,
      );
    }
    if (logDrafts.isNotEmpty) {
      parts.add('${logDrafts.length} daily-list entr${logDrafts.length == 1 ? 'y' : 'ies'} saved');
    }
    if (dsaDraft != null) {
      final d = dsa[dsaDraft.date] ?? DsaDay(date: dsaDraft.date);
      d.done = true;
      d.problems += dsaDraft.problems ?? 0;
      d.minutes += dsaDraft.minutes ?? 0;
      if (dsaDraft.topic.isNotEmpty && d.topic.isEmpty) d.topic = dsaDraft.topic;
      dsa[d.date] = d;
      parts.add('DSA logged');
    }
    final r = _commitTasks(drafts);
    parts.insertAll(0, r);
    touch();
    return parts.isEmpty ? 'Nothing added' : parts.join(', ');
  }

  List<String> _commitTasks(List<Draft> drafts) {
    var added = 0;
    var flagged = 0;
    for (final d in drafts) {
      if (d.surprise && d.courseId != null) {
        surprises.add(_sKey(d.courseId!, d.date));
        flagged++;
        continue;
      }
      final t = Task(
        id: newId(),
        title: d.title,
        date: dkey(d.date),
        startMin: d.startMin,
        durationMin: d.durationMin,
        cat: d.cat,
        courseId: d.courseId,
      );
      t.remindMin = defaultReminder(t);
      tasks.add(t);
      if (t.cat.isExam) _addPrep(t);
      added++;
    }
    final parts = <String>[];
    if (added > 0) parts.add('$added task${added == 1 ? '' : 's'} added');
    if (flagged > 0) parts.add('$flagged surprise-quiz week${flagged == 1 ? '' : 's'} marked');
    return parts;
  }

  // ---------- routine ----------

  bool routineActiveOn(DateTime d) =>
      routine.isNotEmpty && inRange(dkey(d), settings.routineFrom, settings.routineUntil);

  List<RoutineBlock> routineOn(DateTime d) {
    if (!routineActiveOn(d)) return const [];
    final out = routine.where((b) => b.weekday == d.weekday).toList()
      ..sort((a, b) => a.startMin.compareTo(b.startMin));
    return out;
  }

  List<RoutineBlock> routineForWeekday(int wd) {
    final out = routine.where((b) => b.weekday == wd).toList()
      ..sort((a, b) => a.startMin.compareTo(b.startMin));
    return out;
  }

  RoutineBlock? routineTag(DateTime d, String tag) {
    if (tag.isEmpty) return null;
    for (final b in routineOn(d)) {
      if (b.tag == tag) return b;
    }
    return null;
  }

  void saveRoutineBlock(RoutineBlock b) {
    final i = routine.indexWhere((e) => e.id == b.id);
    if (i >= 0) {
      routine[i] = b;
    } else {
      routine.add(b);
    }
    touch();
  }

  void deleteRoutineBlock(String id) {
    routine.removeWhere((e) => e.id == id);
    touch();
  }

  // ---------- daily list ----------

  List<LogItem> get visibleLogItems => logItems.where((i) => !i.hidden).toList();

  LogItem? logItem(String id) {
    for (final i in logItems) {
      if (i.id == id) return i;
    }
    return null;
  }

  LogValue? logValue(String itemId, String key) => logs[key]?[itemId];

  void setLog(String itemId, String key, LogValue? v) {
    if (v == null || v.isEmpty) {
      logs[key]?.remove(itemId);
      if (logs[key]?.isEmpty ?? false) logs.remove(key);
    } else {
      logs.putIfAbsent(key, () => {})[itemId] = v;
    }
    touch();
  }

  /// When the routine expects it on [d] (bedtime: lights out that evening).
  int? targetFor(LogItem i, DateTime d) {
    final b = routineTag(d, i.tag);
    if (b != null) return i.tag == 'lights' ? b.endMin : b.startMin;
    return i.targetTime;
  }

  LogState logState(LogItem i, String key) {
    final v = logValue(i.id, key);
    if (v == null || v.isEmpty) {
      return key.compareTo(dkey(clockNow())) < 0 ? LogState.missed : LogState.none;
    }
    switch (i.type) {
      case LogType.time:
      case LogType.timeDur:
        if (v.t == null) return LogState.done;
        final target = targetFor(i, parseKey(key));
        if (target == null) return LogState.done;
        return v.t! <= target + i.grace ? LogState.onTime : LogState.late;
      case LogType.yesno:
        return v.yes == false ? LogState.missed : LogState.onTime;
      case LogType.rating:
      case LogType.count:
        return LogState.done;
    }
  }

  /// 0..4 for the habit grids, -1 for nothing logged.
  int logLevel(LogItem i, String key) {
    final v = logValue(i.id, key);
    if (i.type == LogType.rating) return v?.n == null ? -1 : (v!.n! - 1).clamp(0, 4).toInt();
    if (i.type == LogType.count) return v?.n == null ? -1 : v!.n!.clamp(0, 4).toInt();
    switch (logState(i, key)) {
      case LogState.onTime:
        return 4;
      case LogState.done:
        return 3;
      case LogState.late:
        return 2;
      case LogState.missed:
        return v == null ? -1 : 0;
      case LogState.none:
        return -1;
    }
  }

  /// Hours slept the night before [d]: bedtime on the evening before, wake on [d].
  int? sleepMinutes(DateTime d) {
    final bed = logValue('slept', dkey(addDays(d, -1)))?.t;
    final wake = logValue('woke', dkey(d))?.t;
    if (bed == null || wake == null) return null;
    final m = wake + 1440 - bed;
    return m > 0 && m < 20 * 60 ? m : null;
  }

  void saveLogItem(LogItem i) {
    final k = logItems.indexWhere((e) => e.id == i.id);
    if (k >= 0) {
      logItems[k] = i;
    } else {
      logItems.add(i);
    }
    touch();
  }

  void moveLogItem(int from, int to) {
    final i = logItems.removeAt(from);
    logItems.insert(to.clamp(0, logItems.length).toInt(), i);
    touch();
  }

  // ---------- DSA ----------

  DsaDay? dsaOn(String key) => dsa[key];
  bool dsaDone(String key) => dsa[key]?.any ?? false;

  void saveDsa(DsaDay d) {
    if (!d.any && d.topic.trim().isEmpty && d.note.trim().isEmpty) {
      dsa.remove(d.date);
    } else {
      dsa[d.date] = d;
    }
    touch();
  }

  int dsaStreak(DateTime today) {
    var d = dateOnly(today);
    if (!dsaDone(dkey(d))) d = addDays(d, -1);
    var n = 0;
    while (dsaDone(dkey(d))) {
      n++;
      d = addDays(d, -1);
    }
    return n;
  }

  int dsaBestStreak() {
    final keys = dsa.keys.where(dsaDone).toList()..sort();
    var best = 0;
    var run = 0;
    DateTime? prev;
    for (final k in keys) {
      final d = parseKey(k);
      run = (prev != null && addDays(prev, 1) == d) ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  int dsaProblems(String from, String until) {
    var n = 0;
    dsa.forEach((k, v) {
      if (inRange(k, from, until)) n += v.problems;
    });
    return n;
  }

  int dsaDays(String from, String until) =>
      dsa.entries.where((e) => inRange(e.key, from, until) && e.value.any).length;

  // ---------- reflections ----------

  Reflection reflectionOn(String key) => reflections[key] ?? Reflection();

  void saveReflection(String key, Reflection r) {
    if (r.isEmpty) {
      reflections.remove(key);
    } else {
      reflections[key] = r;
    }
    touch();
  }

  bool journaledOn(String key) =>
      (journal[key]?.isNotEmpty ?? false) || !(reflections[key]?.isEmpty ?? true);

  /// Triggers written in [from]..[until], most frequent first.
  List<MapEntry<String, int>> triggerCounts(String from, String until) {
    final counts = <String, int>{};
    final shown = <String, String>{};
    reflections.forEach((k, r) {
      final t = r.trigger.trim();
      if (t.isEmpty || !inRange(k, from, until)) return;
      final norm = t.toLowerCase();
      counts[norm] = (counts[norm] ?? 0) + 1;
      shown[norm] = t;
    });
    final out = counts.entries.map((e) => MapEntry(shown[e.key]!, e.value)).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return out;
  }

  /// Every trigger you've written, most frequent first, for one-tap reuse.
  List<String> pastTriggers() => triggerCounts('', '').map((e) => e.key).toList();

  // ---------- journal ----------

  List<JournalBlock> journalOn(String key) => journal[key] ?? const [];

  void addJournalBlocks(String key, List<JournalBlock> blocks) {
    if (blocks.isEmpty) return;
    final list = journal.putIfAbsent(key, () => []);
    list.addAll(blocks);
    touch();
  }

  void removeJournalBlock(String key, String id) {
    journal[key]?.removeWhere((b) => b.id == id);
    if (journal[key]?.isEmpty ?? false) journal.remove(key);
    touch();
  }

  // ---------- manifestations ----------

  void saveManifest(Manifestation m) {
    final i = manifests.indexWhere((e) => e.id == m.id);
    if (i >= 0) {
      manifests[i] = m;
    } else {
      manifests.insert(0, m);
    }
    touch();
  }

  void deleteManifest(String id) {
    manifests.removeWhere((e) => e.id == id);
    touch();
  }

  // ---------- reminders ----------

  List<Reminder> upcomingReminders(DateTime now) {
    final out = <Reminder>[];
    final horizon = now.add(const Duration(days: 60));
    for (final t in tasks) {
      if (t.remindMin == null || t.status != TaskStatus.none) continue;
      final d = parseKey(t.date);
      final when = DateTime(d.year, d.month, d.day, t.remindMin! ~/ 60, t.remindMin! % 60);
      if (!when.isAfter(now) || when.isAfter(horizon)) continue;
      final c = courseById(t.courseId);
      final bits = <String>[
        if (t.startMin != null) fmtMin(t.startMin!),
        t.cat.label,
        if (c != null) c.short,
        if (t.note.isNotEmpty) t.note,
      ];
      out.add(Reminder(when, t.title, bits.join(' · ')));
    }
    if (settings.classReminders) {
      for (var i = 0; i < 7; i++) {
        final day = addDays(now, i);
        for (final s in classesOn(day)) {
          final c = courseById(s.courseId)!;
          final st = s.startMin - 10;
          final when = DateTime(day.year, day.month, day.day, st ~/ 60, st % 60);
          if (!when.isAfter(now)) continue;
          final sq = isSurprise(c.id, day) ? ' · surprise quiz possible' : '';
          out.add(Reminder(when, '${c.short} ${s.kind} at ${fmtMin(s.startMin)}',
              '${s.room.isEmpty ? c.name : s.room}$sq'));
        }
      }
    }
    for (var i = 0; i < 7; i++) {
      final day = dateOnly(addDays(now, i));
      final key = dkey(day);
      if (settings.routineReminders) {
        for (final b in routineOn(day)) {
          if (!b.remind) continue;
          final when = DateTime(day.year, day.month, day.day, b.startMin ~/ 60, b.startMin % 60);
          if (!when.isAfter(now)) continue;
          out.add(Reminder(when, b.title, b.note.isEmpty ? fmtMin(b.startMin) : b.note));
        }
      }
      final nudge = settings.dsaNudgeMin;
      if (nudge != null && !dsaDone(key)) {
        final when = DateTime(day.year, day.month, day.day, nudge ~/ 60, nudge % 60);
        if (when.isAfter(now)) {
          out.add(Reminder(when, 'DSA not done yet', 'One problem, 20 minutes, before dinner.'));
        }
      }
      final jr = settings.journalReminderMin;
      if (jr != null && !journaledOn(key)) {
        final when = DateTime(day.year, day.month, day.day, jr ~/ 60, jr % 60);
        if (when.isAfter(now)) {
          out.add(Reminder(when, 'Journal: five lines',
              'Slept and woke, sadhana, one pattern to stop, what worked, one if-then plan.'));
        }
      }
    }
    out.sort((a, b) => a.when.compareTo(b.when));
    return out;
  }
}

/// The one shared instance.
final AppState app = AppState();
