import 'package:flutter/material.dart';

// ---------- clock ----------

/// Set only by tests and screenshot runs; the app always uses the real time.
DateTime? testNow;
DateTime clockNow() => testNow ?? DateTime.now();

// ---------- ids & date helpers ----------

int _seq = 0;
String newId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_seq++ % 1296).toRadixString(36)}';

String two(int n) => n.toString().padLeft(2, '0');
String dkey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
DateTime parseKey(String k) {
  final p = k.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
DateTime weekStart(DateTime d) => addDays(d, 1 - d.weekday);
bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

const wdShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const wdLong = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const monShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const monLong = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September',
  'October', 'November', 'December'
];

String fmtMin(int m) {
  final h = (m ~/ 60) % 24;
  final mm = m % 60;
  final ap = h < 12 ? 'AM' : 'PM';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return mm == 0 ? '$h12 $ap' : '$h12:${two(mm)} $ap';
}

String fmtDate(DateTime d) => '${wdShort[d.weekday - 1]}, ${d.day} ${monShort[d.month - 1]}';

/// "1 h 20 min", "45 min".
String fmtDur(int m) {
  if (m < 60) return '$m min';
  final h = m ~/ 60;
  final r = m % 60;
  return r == 0 ? '$h h' : '$h h $r min';
}

/// Inclusive yyyy-mm-dd range check; null ends are open.
bool inRange(String key, String? from, String? until) {
  if (from != null && from.isNotEmpty && key.compareTo(from) < 0) return false;
  if (until != null && until.isNotEmpty && key.compareTo(until) > 0) return false;
  return true;
}

String relDate(DateTime d, DateTime now) {
  final diff = dateOnly(d).difference(dateOnly(now)).inHours;
  final days = (diff / 24).round();
  if (days == 0) return 'Today';
  if (days == 1) return 'Tomorrow';
  if (days == -1) return 'Yesterday';
  return fmtDate(d);
}

// ---------- enums ----------

enum TaskStatus { none, done, partial, missed }

double statusScore(TaskStatus s) {
  switch (s) {
    case TaskStatus.done:
      return 1.0;
    case TaskStatus.partial:
      return 0.5;
    default:
      return 0.0;
  }
}

enum Cat { study, quiz, labTest, midsem, compre, assignment, project, personal, health, errand, social }

extension CatX on Cat {
  String get label {
    switch (this) {
      case Cat.study:
        return 'Study';
      case Cat.quiz:
        return 'Quiz';
      case Cat.labTest:
        return 'Lab Test';
      case Cat.midsem:
        return 'Midsem';
      case Cat.compre:
        return 'Compre';
      case Cat.assignment:
        return 'Assignment';
      case Cat.project:
        return 'Project';
      case Cat.personal:
        return 'Personal';
      case Cat.health:
        return 'Health';
      case Cat.errand:
        return 'Errand';
      case Cat.social:
        return 'Social';
    }
  }

  /// Dated academic events that get an automatic "study for" task.
  bool get isExam =>
      this == Cat.quiz ||
      this == Cat.labTest ||
      this == Cat.midsem ||
      this == Cat.compre ||
      this == Cat.assignment;

  bool get isStudy => index <= Cat.assignment.index;

  Color get color {
    switch (this) {
      case Cat.study:
        return const Color(0xFF5B8DEF);
      case Cat.quiz:
        return const Color(0xFFF2A93B);
      case Cat.labTest:
        return const Color(0xFFE67C73);
      case Cat.midsem:
        return const Color(0xFFEF5350);
      case Cat.compre:
        return const Color(0xFFAB47BC);
      case Cat.assignment:
        return const Color(0xFF26A69A);
      case Cat.project:
        return const Color(0xFF7986CB);
      case Cat.personal:
        return const Color(0xFF8D99AE);
      case Cat.health:
        return const Color(0xFF66BB6A);
      case Cat.errand:
        return const Color(0xFFFF8A65);
      case Cat.social:
        return const Color(0xFFEC407A);
    }
  }

  IconData get icon {
    switch (this) {
      case Cat.study:
        return Icons.menu_book_outlined;
      case Cat.quiz:
        return Icons.quiz_outlined;
      case Cat.labTest:
        return Icons.science_outlined;
      case Cat.midsem:
        return Icons.edit_note;
      case Cat.compre:
        return Icons.school_outlined;
      case Cat.assignment:
        return Icons.assignment_outlined;
      case Cat.project:
        return Icons.code;
      case Cat.personal:
        return Icons.person_outline;
      case Cat.health:
        return Icons.fitness_center;
      case Cat.errand:
        return Icons.shopping_bag_outlined;
      case Cat.social:
        return Icons.people_outline;
    }
  }
}

Cat catFromName(String? n) => Cat.values.firstWhere((c) => c.name == n, orElse: () => Cat.personal);
TaskStatus statusFromName(String? n) =>
    TaskStatus.values.firstWhere((c) => c.name == n, orElse: () => TaskStatus.none);

const coursePalette = <Color>[
  Color(0xFF4F9DDE),
  Color(0xFF33B679),
  Color(0xFFE67C73),
  Color(0xFF9E69AF),
  Color(0xFFF6BF26),
  Color(0xFF039BE5),
  Color(0xFFF4511E),
  Color(0xFF7CB342),
  Color(0xFFD81B60),
  Color(0xFF8E24AA),
  Color(0xFF009688),
  Color(0xFFC0A060),
];

// ---------- data classes ----------

class Task {
  String id;
  String title;
  String date; // yyyy-mm-dd
  int? startMin; // null = any time that day
  int durationMin;
  Cat cat;
  String? courseId;
  TaskStatus status;
  String note;
  int? remindMin; // minute of day on [date]; null = no reminder
  String? linkedTo; // exam task this study task was created for
  String? origin; // task this one was copied from
  bool reviewed;

  Task({
    required this.id,
    required this.title,
    required this.date,
    this.startMin,
    this.durationMin = 60,
    this.cat = Cat.personal,
    this.courseId,
    this.status = TaskStatus.none,
    this.note = '',
    this.remindMin,
    this.linkedTo,
    this.origin,
    this.reviewed = false,
  });

  int? get endMin => startMin == null ? null : startMin! + durationMin;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date,
        'startMin': startMin,
        'durationMin': durationMin,
        'cat': cat.name,
        'courseId': courseId,
        'status': status.name,
        'note': note,
        'remindMin': remindMin,
        'linkedTo': linkedTo,
        'origin': origin,
        'reviewed': reviewed,
      };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: j['id'] as String,
        title: (j['title'] ?? '') as String,
        date: j['date'] as String,
        startMin: j['startMin'] as int?,
        durationMin: (j['durationMin'] ?? 60) as int,
        cat: catFromName(j['cat'] as String?),
        courseId: j['courseId'] as String?,
        status: statusFromName(j['status'] as String?),
        note: (j['note'] ?? '') as String,
        remindMin: j['remindMin'] as int?,
        linkedTo: j['linkedTo'] as String?,
        origin: j['origin'] as String?,
        reviewed: (j['reviewed'] ?? false) as bool,
      );

  Task copy() => Task.fromJson(toJson());
}

class Course {
  String id;
  String name;
  List<String> abbrs;
  int colorIdx;

  Course({required this.id, required this.name, List<String>? abbrs, this.colorIdx = 0})
      : abbrs = abbrs ?? [];

  Color get color => coursePalette[colorIdx % coursePalette.length];
  String get short => abbrs.isNotEmpty ? abbrs.first : name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'abbrs': abbrs, 'colorIdx': colorIdx};
  factory Course.fromJson(Map<String, dynamic> j) => Course(
        id: j['id'] as String,
        name: (j['name'] ?? '') as String,
        abbrs: ((j['abbrs'] ?? []) as List).map((e) => e.toString()).toList(),
        colorIdx: (j['colorIdx'] ?? 0) as int,
      );
}

class ClassSlot {
  String id;
  String courseId;
  int weekday; // 1 = Monday
  int startMin;
  int endMin;
  String kind; // Lecture / Tutorial / Lab
  String room;
  String? from; // first date the class runs (yyyy-mm-dd), null = always
  String? until; // last date, null = no end

  ClassSlot({
    required this.id,
    required this.courseId,
    required this.weekday,
    required this.startMin,
    required this.endMin,
    this.kind = 'Lecture',
    this.room = '',
    this.from,
    this.until,
  });

  bool runsOn(String key) => inRange(key, from, until);

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'weekday': weekday,
        'startMin': startMin,
        'endMin': endMin,
        'kind': kind,
        'room': room,
        'from': from,
        'until': until,
      };
  factory ClassSlot.fromJson(Map<String, dynamic> j) => ClassSlot(
        id: j['id'] as String,
        courseId: j['courseId'] as String,
        weekday: j['weekday'] as int,
        startMin: j['startMin'] as int,
        endMin: j['endMin'] as int,
        kind: (j['kind'] ?? 'Lecture') as String,
        room: (j['room'] ?? '') as String,
        from: j['from'] as String?,
        until: j['until'] as String?,
      );
}

enum JSection { day, interactions, learnings, mistakes, improvements }

extension JSectionX on JSection {
  String get label {
    switch (this) {
      case JSection.day:
        return 'My day';
      case JSection.interactions:
        return 'Interactions';
      case JSection.learnings:
        return 'Learnings';
      case JSection.mistakes:
        return 'Keep in mind next time';
      case JSection.improvements:
        return 'How I will improve';
    }
  }

  String get emoji {
    switch (this) {
      case JSection.day:
        return '🗓️';
      case JSection.interactions:
        return '🤝';
      case JSection.learnings:
        return '💡';
      case JSection.mistakes:
        return '⚠️';
      case JSection.improvements:
        return '📈';
    }
  }

  Color get color {
    switch (this) {
      case JSection.day:
        return const Color(0xFF5B8DEF);
      case JSection.interactions:
        return const Color(0xFFEC407A);
      case JSection.learnings:
        return const Color(0xFF33B679);
      case JSection.mistakes:
        return const Color(0xFFF2A93B);
      case JSection.improvements:
        return const Color(0xFFAB47BC);
    }
  }
}

JSection sectionFromName(String? n) =>
    JSection.values.firstWhere((c) => c.name == n, orElse: () => JSection.day);

class JournalBlock {
  String id;
  JSection section;
  String text;
  bool star;

  JournalBlock({required this.id, required this.section, required this.text, this.star = false});

  Map<String, dynamic> toJson() => {'id': id, 'section': section.name, 'text': text, 'star': star};
  factory JournalBlock.fromJson(Map<String, dynamic> j) => JournalBlock(
        id: (j['id'] ?? newId()) as String,
        section: sectionFromName(j['section'] as String?),
        text: (j['text'] ?? '') as String,
        star: (j['star'] ?? false) as bool,
      );
}

class Manifestation {
  String id;
  String text;
  String created;
  bool pinned;

  Manifestation({required this.id, required this.text, required this.created, this.pinned = false});

  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'created': created, 'pinned': pinned};
  factory Manifestation.fromJson(Map<String, dynamic> j) => Manifestation(
        id: j['id'] as String,
        text: (j['text'] ?? '') as String,
        created: (j['created'] ?? '') as String,
        pinned: (j['pinned'] ?? false) as bool,
      );
}

class Settings {
  Map<String, int> leadDays = {'quiz': 7, 'labTest': 7, 'midsem': 14, 'compre': 21, 'assignment': 3};
  int studyReminderMin = 18 * 60; // reminder time for auto study tasks
  int taskLeadMin = 10; // minutes before a timed task
  bool reviewOn = true;
  int reviewMin = 21 * 60 + 30;
  bool classReminders = false;
  String speechLocale = 'en_IN';
  String speechMode = 'google'; // google / system / keyboard / continuous
  String theme = 'dark'; // dark / light / system
  bool showRoutine = true;
  bool routineReminders = true;
  String routineFrom = '';
  String routineUntil = '';
  int? dsaNudgeMin = 18 * 60; // "DSA not done yet" reminder; null = off
  int? journalReminderMin = 13 * 60 + 25; // after lunch; null = off
  List<String> seeds = [];
  String focusPattern = '';
  String focusSince = '';
  List<DateSpan> classBreaks = [];

  Map<String, dynamic> toJson() => {
        'leadDays': leadDays,
        'studyReminderMin': studyReminderMin,
        'taskLeadMin': taskLeadMin,
        'reviewOn': reviewOn,
        'reviewMin': reviewMin,
        'classReminders': classReminders,
        'speechLocale': speechLocale,
        'speechMode': speechMode,
        'theme': theme,
        'showRoutine': showRoutine,
        'routineReminders': routineReminders,
        'routineFrom': routineFrom,
        'routineUntil': routineUntil,
        'dsaNudgeMin': dsaNudgeMin,
        'journalReminderMin': journalReminderMin,
        'seeds': seeds,
        'focusPattern': focusPattern,
        'focusSince': focusSince,
        'classBreaks': classBreaks.map((e) => e.toJson()).toList(),
      };

  static Settings fromJson(Map<String, dynamic> j) {
    final s = Settings();
    final ld = j['leadDays'];
    if (ld is Map) {
      ld.forEach((k, v) {
        if (v is int) s.leadDays[k.toString()] = v;
      });
    }
    s.studyReminderMin = (j['studyReminderMin'] ?? s.studyReminderMin) as int;
    s.taskLeadMin = (j['taskLeadMin'] ?? s.taskLeadMin) as int;
    s.reviewOn = (j['reviewOn'] ?? s.reviewOn) as bool;
    s.reviewMin = (j['reviewMin'] ?? s.reviewMin) as int;
    s.classReminders = (j['classReminders'] ?? s.classReminders) as bool;
    s.speechLocale = (j['speechLocale'] ?? s.speechLocale) as String;
    s.speechMode = (j['speechMode'] ?? s.speechMode) as String;
    s.theme = (j['theme'] ?? s.theme) as String;
    s.showRoutine = (j['showRoutine'] ?? s.showRoutine) as bool;
    s.routineReminders = (j['routineReminders'] ?? s.routineReminders) as bool;
    s.routineFrom = (j['routineFrom'] ?? '') as String;
    s.routineUntil = (j['routineUntil'] ?? '') as String;
    s.dsaNudgeMin = j.containsKey('dsaNudgeMin') ? j['dsaNudgeMin'] as int? : s.dsaNudgeMin;
    s.journalReminderMin =
        j.containsKey('journalReminderMin') ? j['journalReminderMin'] as int? : s.journalReminderMin;
    s.seeds = ((j['seeds'] ?? []) as List).map((e) => e.toString()).toList();
    s.focusPattern = (j['focusPattern'] ?? '') as String;
    s.focusSince = (j['focusSince'] ?? '') as String;
    s.classBreaks = ((j['classBreaks'] ?? []) as List)
        .map((e) => DateSpan.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return s;
  }
}

class Reminder {
  final DateTime when;
  final String title;
  final String body;
  const Reminder(this.when, this.title, this.body);
}

/// A named date range, e.g. the mid-semester exam week when there are no classes.
class DateSpan {
  String from;
  String until;
  String label;
  DateSpan({required this.from, required this.until, this.label = ''});

  bool contains(String key) => inRange(key, from, until);

  Map<String, dynamic> toJson() => {'from': from, 'until': until, 'label': label};
  factory DateSpan.fromJson(Map<String, dynamic> j) => DateSpan(
        from: (j['from'] ?? '') as String,
        until: (j['until'] ?? '') as String,
        label: (j['label'] ?? '') as String,
      );
}

// ---------- daily routine ----------

enum RKind { sleep, care, sadhana, dsa, study, mind, walk, free }

extension RKindX on RKind {
  String get label {
    switch (this) {
      case RKind.sleep:
        return 'Sleep';
      case RKind.care:
        return 'Meals, bath, room';
      case RKind.sadhana:
        return 'Sadhana';
      case RKind.dsa:
        return 'DSA';
      case RKind.study:
        return 'Study';
      case RKind.mind:
        return 'Journal, planning';
      case RKind.walk:
        return 'Walk';
      case RKind.free:
        return 'Free, projects';
    }
  }

  Color get color {
    switch (this) {
      case RKind.sleep:
        return const Color(0xFF3A4180);
      case RKind.care:
        return const Color(0xFF6C7A80);
      case RKind.sadhana:
        return const Color(0xFFE58F2A);
      case RKind.dsa:
        return const Color(0xFFC02A5E);
      case RKind.study:
        return const Color(0xFF2A8F8A);
      case RKind.mind:
        return const Color(0xFFB8893A);
      case RKind.walk:
        return const Color(0xFF55636A);
      case RKind.free:
        return const Color(0xFF7C8CA0);
    }
  }
}

RKind rkindFromName(String? n) => RKind.values.firstWhere((c) => c.name == n, orElse: () => RKind.free);

/// One block of the weekly routine: repeats on [weekday] between the routine's dates.
class RoutineBlock {
  String id;
  int weekday; // 1 = Monday
  int startMin;
  int endMin;
  RKind kind;
  String title;
  String note;
  bool remind;
  String tag; // wake / sadhanaAm / sadhanaPm / dsa / journal / hand / lights, or ''

  RoutineBlock({
    required this.id,
    required this.weekday,
    required this.startMin,
    required this.endMin,
    required this.kind,
    required this.title,
    this.note = '',
    this.remind = false,
    this.tag = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'weekday': weekday,
        'startMin': startMin,
        'endMin': endMin,
        'kind': kind.name,
        'title': title,
        'note': note,
        'remind': remind,
        'tag': tag,
      };
  factory RoutineBlock.fromJson(Map<String, dynamic> j) => RoutineBlock(
        id: j['id'] as String,
        weekday: j['weekday'] as int,
        startMin: j['startMin'] as int,
        endMin: j['endMin'] as int,
        kind: rkindFromName(j['kind'] as String?),
        title: (j['title'] ?? '') as String,
        note: (j['note'] ?? '') as String,
        remind: (j['remind'] ?? false) as bool,
        tag: (j['tag'] ?? '') as String,
      );

  RoutineBlock copy() => RoutineBlock.fromJson(toJson());
}

// ---------- daily DSA practice ----------

class DsaDay {
  String date;
  bool done;
  int problems; // solved on your own
  int minutes;
  String topic;
  String note;

  DsaDay({
    required this.date,
    this.done = false,
    this.problems = 0,
    this.minutes = 0,
    this.topic = '',
    this.note = '',
  });

  bool get any => done || problems > 0 || minutes > 0;

  Map<String, dynamic> toJson() => {
        'date': date,
        'done': done,
        'problems': problems,
        'minutes': minutes,
        'topic': topic,
        'note': note,
      };
  factory DsaDay.fromJson(Map<String, dynamic> j) => DsaDay(
        date: j['date'] as String,
        done: (j['done'] ?? false) as bool,
        problems: (j['problems'] ?? 0) as int,
        minutes: (j['minutes'] ?? 0) as int,
        topic: (j['topic'] ?? '') as String,
        note: (j['note'] ?? '') as String,
      );
}

/// One week of the "DSA roadmap to SI season" sheet.
class RoadmapWeek {
  final int week;
  final String starts; // yyyy-mm-dd, a Monday
  final String solve;
  final String watch;
  final int planned;
  final String contest;
  final String also;
  final int hours;
  final String phase;
  const RoadmapWeek(this.week, this.starts, this.solve, this.watch, this.planned, this.contest,
      this.also, this.hours, this.phase);
}

// ---------- daily list (times, sadhana, habits) ----------

enum LogType { time, timeDur, yesno, rating, count }

LogType logTypeFromName(String? n) =>
    LogType.values.firstWhere((c) => c.name == n, orElse: () => LogType.yesno);

const logIcons = <String, IconData>{
  'sun': Icons.wb_sunny_outlined,
  'moon': Icons.bedtime_outlined,
  'bath': Icons.shower_outlined,
  'sadhana': Icons.self_improvement,
  'hand': Icons.back_hand_outlined,
  'mood': Icons.mood,
  'book': Icons.menu_book_outlined,
  'run': Icons.directions_run,
  'water': Icons.water_drop_outlined,
  'star': Icons.star_outline,
  'phone': Icons.phone_android,
  'check': Icons.check_circle_outline,
};

class LogItem {
  String id;
  String name;
  LogType type;
  int? targetTime; // minute of day the routine expects it; bedtime can be past 1440
  int? targetMinutes; // for time + duration items
  int winStart; // window used to turn "7" into 7 AM or 7 PM
  int winEnd;
  int grace; // minutes after the target that still count as on time
  String tag; // links to a routine block tag for the target time
  List<String> words; // what you might say for it
  int color;
  String icon;
  bool hidden;
  bool previousNight; // bedtime: stored on the evening's date, shown the next morning

  LogItem({
    required this.id,
    required this.name,
    required this.type,
    this.targetTime,
    this.targetMinutes,
    this.winStart = 0,
    this.winEnd = 1440,
    this.grace = 15,
    this.tag = '',
    List<String>? words,
    this.color = 0xFF5B8DEF,
    this.icon = 'check',
    this.hidden = false,
    this.previousNight = false,
  }) : words = words ?? [];

  Color get colour => Color(color);
  IconData get iconData => logIcons[icon] ?? Icons.check_circle_outline;
  bool get hasTime => type == LogType.time || type == LogType.timeDur;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'targetTime': targetTime,
        'targetMinutes': targetMinutes,
        'winStart': winStart,
        'winEnd': winEnd,
        'grace': grace,
        'tag': tag,
        'words': words,
        'color': color,
        'icon': icon,
        'hidden': hidden,
        'previousNight': previousNight,
      };
  factory LogItem.fromJson(Map<String, dynamic> j) => LogItem(
        id: j['id'] as String,
        name: (j['name'] ?? '') as String,
        type: logTypeFromName(j['type'] as String?),
        targetTime: j['targetTime'] as int?,
        targetMinutes: j['targetMinutes'] as int?,
        winStart: (j['winStart'] ?? 0) as int,
        winEnd: (j['winEnd'] ?? 1440) as int,
        grace: (j['grace'] ?? 15) as int,
        tag: (j['tag'] ?? '') as String,
        words: ((j['words'] ?? []) as List).map((e) => e.toString()).toList(),
        color: (j['color'] ?? 0xFF5B8DEF) as int,
        icon: (j['icon'] ?? 'check') as String,
        hidden: (j['hidden'] ?? false) as bool,
        previousNight: (j['previousNight'] ?? false) as bool,
      );
}

class LogValue {
  int? t; // minute of day; above 1440 means after midnight (bedtime)
  int? m; // minutes taken
  int? n; // count or rating
  bool? yes;

  LogValue({this.t, this.m, this.n, this.yes});

  bool get isEmpty => t == null && m == null && n == null && yes == null;

  Map<String, dynamic> toJson() => {
        if (t != null) 't': t,
        if (m != null) 'm': m,
        if (n != null) 'n': n,
        if (yes != null) 'yes': yes,
      };
  factory LogValue.fromJson(Map<String, dynamic> j) =>
      LogValue(t: j['t'] as int?, m: j['m'] as int?, n: j['n'] as int?, yes: j['yes'] as bool?);
}

/// The routine's five-line journal: one pattern to stop, what worked, an if-then plan.
class Reflection {
  String before; // what I was doing in the ten minutes before a missed sadhana
  String trigger;
  String action;
  String cost;
  String worked;
  String ifWhen;
  String thenDo;

  Reflection({
    this.before = '',
    this.trigger = '',
    this.action = '',
    this.cost = '',
    this.worked = '',
    this.ifWhen = '',
    this.thenDo = '',
  });

  bool get isEmpty =>
      [before, trigger, action, cost, worked, ifWhen, thenDo].every((e) => e.trim().isEmpty);
  bool get hasPlan => ifWhen.trim().isNotEmpty || thenDo.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'before': before,
        'trigger': trigger,
        'action': action,
        'cost': cost,
        'worked': worked,
        'ifWhen': ifWhen,
        'thenDo': thenDo,
      };
  factory Reflection.fromJson(Map<String, dynamic> j) => Reflection(
        before: (j['before'] ?? '') as String,
        trigger: (j['trigger'] ?? '') as String,
        action: (j['action'] ?? '') as String,
        cost: (j['cost'] ?? '') as String,
        worked: (j['worked'] ?? '') as String,
        ifWhen: (j['ifWhen'] ?? '') as String,
        thenDo: (j['thenDo'] ?? '') as String,
      );
}

/// Minute-of-day as a clock time, folding bedtimes past midnight back into 0-24 h.
String fmtClock(int m) => fmtMin(((m % 1440) + 1440) % 1440);
