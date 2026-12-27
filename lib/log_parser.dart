// Reads "woke up at 6:15, did sadhana at 7 for 50 minutes, solved 3 DSA problems"
// (or the same in Hinglish / Hindi) into daily-list values and a DSA entry.
// Plain rules on the phone, no AI.

import 'models.dart';
import 'parser.dart';

class LogDraft {
  final String itemId;
  String date; // the day the value is stored under
  LogValue value;
  LogDraft(this.itemId, this.date, this.value);
}

class DsaDraft {
  String date;
  int? problems;
  int? minutes;
  String topic;
  DsaDraft(this.date, {this.problems, this.minutes, this.topic = ''});
}

class SmartResult {
  final List<Draft> tasks;
  final List<LogDraft> logs;
  final DsaDraft? dsa;
  /// What was left over (not a daily-list entry or DSA), e.g. for the journal.
  final String rest;
  const SmartResult(this.tasks, this.logs, this.dsa, this.rest);
  bool get isEmpty => tasks.isEmpty && logs.isEmpty && dsa == null;
}

RegExp _r(String p) => RegExp(p, caseSensitive: false);

const _w = r'a-z0-9\u0900-\u097F';

bool _hasWord(String text, String word) {
  final w = word.trim().toLowerCase();
  if (w.isEmpty) return false;
  final pat = w.split(RegExp(r'\s+')).map(RegExp.escape).join(r'[\s-]+');
  return _r('(?<![$_w])$pat(?![$_w])').hasMatch(text);
}

// Something already happened ("woke", "kiya", "ho gaya", "solved"...).
final _past = _r(
    r"\b(woke|got up|slept|fell asleep|did|done|finished|completed|solved|meditated|bathed|showered|had|went|practiced|practised|wrote|kiya|kiye|kiyaa|kia|ki|kar li|kar liya|kar liye|kar lia|kar chuka|ho gaya|ho gayi|ho gai|ho gya|hogaya|hogayi|hua|hui|utha|uthi|uth gaya|uth gayi|soya|soyi|so gaya|so gayi|naha liya|naha li|nahaya|nahayi|liya|li|padha|padhi|jaaga|jaagi|jaga)\b");
// Something still to do ("tomorrow", "remind me", "will")...
final _future = _r(
    r"\b(tomorrow|tmrw|will|going to|gonna|remind|reminder|alarm|plan|planning|karna hai|karni hai|karunga|karungi|jana hai|hoga|hogi|next)\b");
final _yesterday = _r(r'\b(yesterday|last night|kal raat|kal|kal ko)\b');
final _morningWords = _r(r'\b(morning|subah|subha|savere|sawere)\b');
final _nightWords = _r(r'\b(night|evening|raat|shaam|sham|sone se pehle|before sleep|before bed)\b');
final _negative = _r(r"\b(no|not|didn'?t|did not|skip|skipped|missed|nahi|nahin|nhi|na|miss)\b");

const _numWords = {
  'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, 'eight': 8, 'nine': 9,
  'ten': 10, 'eleven': 11, 'twelve': 12, 'ek': 1, 'do': 2, 'teen': 3, 'char': 4, 'chaar': 4,
  'paanch': 5, 'panch': 5, 'chhe': 6, 'chheh': 6, 'saat': 7, 'aath': 8, 'nau': 9, 'das': 10,
  'gyarah': 11, 'barah': 12, 'a': 1, 'an': 1,
};

String _digits(String s) {
  final keys = _numWords.keys.join('|');
  return s.replaceAllMapped(
      _r(r'\b(' + keys + r")\b(?=\s+(?:baje|bje|ghante|ghanta|hours?|hrs?|minutes?|mins?|problems?|questions?|qs|sawal|sawaal|prashn|leetcode|o'?clock|am|pm)\b)"),
      (m) => '${_numWords[m.group(1)!.toLowerCase()]}');
}

class _Time {
  final int h;
  final int m;
  final String? ap;
  final int start;
  final int end;
  _Time(this.h, this.m, this.ap, this.start, this.end);
}

/// Every clock time in [s], in order.
List<_Time> _times(String s) {
  final out = <_Time>[];
  final taken = <List<int>>[];
  bool free(int a, int b) => taken.every((t) => b <= t[0] || a >= t[1]);
  void add(_Time t) {
    if (free(t.start, t.end)) {
      out.add(t);
      taken.add([t.start, t.end]);
    }
  }

  const ap = r'(a\.?m\.?|p\.?m\.?)';
  for (final m in _r(r'\b(\d{1,2})[:.](\d{2})\s*' + ap + r'?(?![a-z0-9])').allMatches(s)) {
    final h = int.parse(m.group(1)!);
    final mi = int.parse(m.group(2)!);
    if (h <= 23 && mi <= 59) add(_Time(h, mi, m.group(3), m.start, m.end));
  }
  for (final m in _r(r'\b(\d{1,2})\s*' + ap + r'(?![a-z0-9])').allMatches(s)) {
    final h = int.parse(m.group(1)!);
    if (h >= 1 && h <= 12) add(_Time(h, 0, m.group(2), m.start, m.end));
  }
  for (final m in _r(r"\b(?:(saadhe|sadhe|saade|sava|sawa|paune|pone)\s+)?(\d{1,2})\s*(?:baje|bje|o'?clock)\b")
      .allMatches(s)) {
    final h = int.parse(m.group(2)!);
    if (h > 23) continue;
    final pre = (m.group(1) ?? '').toLowerCase();
    var hh = h;
    var mi = 0;
    if (pre.startsWith('sa') && (pre.contains('dh') || pre == 'saade')) {
      mi = 30;
    } else if (pre == 'sava' || pre == 'sawa') {
      mi = 15;
    } else if (pre == 'paune' || pre == 'pone') {
      hh = h == 0 ? 23 : h - 1;
      mi = 45;
    }
    add(_Time(hh, mi, null, m.start, m.end));
  }
  for (final m in _r(r'\b(dedh|derh|dhai|dhaai|adhai)\s*(?:baje|bje)\b').allMatches(s)) {
    add(_Time(m.group(1)!.toLowerCase().startsWith('de') ? 1 : 2, 30, null, m.start, m.end));
  }
  for (final m in _r(r'\b(?:at|around|by|@)\s+(\d{1,2})\b(?![:.]\d)').allMatches(s)) {
    final h = int.parse(m.group(1)!);
    if (h <= 23) add(_Time(h, 0, null, m.start, m.end));
  }
  for (final m in _r(r'\b(\d{1,2})\s+(?:pe|par|ko)\b').allMatches(s)) {
    final h = int.parse(m.group(1)!);
    if (h >= 1 && h <= 23) add(_Time(h, 0, null, m.start, m.end));
  }
  out.sort((a, b) => a.start.compareTo(b.start));
  return out;
}

/// Turns 7 (no AM/PM) into the reading that falls inside the item's window.
int resolveInWindow(int h, int mi, String? ap, int winStart, int winEnd) {
  int fit(int v) {
    if (v < winStart && v + 1440 <= winEnd) return v + 1440;
    return v;
  }

  if (ap != null && ap.isNotEmpty) {
    final pm = ap.toLowerCase().startsWith('p');
    var hh = h % 12;
    if (pm) hh += 12;
    return fit(hh * 60 + mi);
  }
  if (h > 12 || h == 0) return fit((h % 24) * 60 + mi);
  final base = (h % 12) * 60 + mi;
  final options = [base, base + 720, base + 1440, base + 2160];
  for (final o in options) {
    if (o >= winStart && o <= winEnd) return o;
  }
  // Nothing fits: take the closest reading.
  final mid = (winStart + winEnd) / 2;
  options.sort((a, b) => (a - mid).abs().compareTo((b - mid).abs()));
  return options.first;
}

int? _minutes(String s) {
  var total = 0;
  var found = false;
  var m = _r(r'\b(half\s+an?\s+hour|half\s+hour|aadha\s+ghanta|adha\s+ghanta|aadhe\s+ghante)\b').firstMatch(s);
  if (m != null) {
    total += 30;
    found = true;
  }
  m = _r(r'\b(dedh|derh|dhai|dhaai)\s+(?:ghante|ghanta)\b').firstMatch(s);
  if (m != null) {
    total += m.group(1)!.toLowerCase().startsWith('de') ? 90 : 150;
    found = true;
  }
  m = _r(r'\b(\d+(?:\.\d+)?)\s*(?:hours?|hrs?|hr|ghante|ghanta|ghanton)\b').firstMatch(s);
  if (m != null) {
    total += (double.parse(m.group(1)!) * 60).round();
    found = true;
  }
  m = _r(r'\b(\d+)\s*(?:minutes?|mins?|mint|minat)\b').firstMatch(s);
  if (m != null) {
    total += int.parse(m.group(1)!);
    found = true;
  }
  return found ? total : null;
}

String _stripDurations(String s) => s
    .replaceAll(_r(r'\b(?:for\s+)?(half\s+an?\s+hour|half\s+hour|aadha\s+ghanta|adha\s+ghanta|aadhe\s+ghante)\b'), ' ')
    .replaceAll(_r(r'\b(?:for\s+)?(dedh|derh|dhai|dhaai)\s+(?:ghante|ghanta)\b'), ' ')
    .replaceAll(_r(r'\b(?:for\s+)?\d+(?:\.\d+)?\s*(?:hours?|hrs?|hr|ghante|ghanta|ghanton)\b'), ' ')
    .replaceAll(_r(r'\b(?:for\s+)?\d+\s*(?:minutes?|mins?|mint|minat)\b'), ' ');

int? _rating(String s) {
  final m = _r(r'\b([1-5])\s*(?:/\s*5|out of 5|outta 5)?\b').firstMatch(s);
  if (m != null && _r(r'\b(mood|feeling|felt)\b').hasMatch(s)) return int.parse(m.group(1)!);
  if (_r(r'\b(amazing|awesome|great|excellent|bahut achha|bahut acha|bahut achhi|very good|mast)\b').hasMatch(s)) return 5;
  if (_r(r'\b(very bad|terrible|awful|bahut bura|bahut kharab|worst)\b').hasMatch(s)) return 1;
  if (_r(r'\b(good|achha|acha|achhi|happy|nice|fine)\b').hasMatch(s)) return 4;
  if (_r(r'\b(bad|bura|kharab|sad|low|tired|thaka)\b').hasMatch(s)) return 2;
  if (_r(r'\b(okay|ok|theek|thik|so so|average|normal)\b').hasMatch(s)) return 3;
  return null;
}

// ---------- clauses ----------

class Clause {
  final String text;
  final String sep; // separator that followed it in the original text
  Clause(this.text, this.sep);
}

final _clauseSep = _r(
    r'\s*(?:[.;!?।\n]+(?=\s|$)|,|\s(?:and then|aur phir|uske baad|after that|then|phir|and|aur|&)\s)\s*');

List<Clause> splitClauses(String text) {
  final out = <Clause>[];
  var last = 0;
  for (final m in _clauseSep.allMatches(text)) {
    out.add(Clause(text.substring(last, m.start), m.group(0)!));
    last = m.end;
  }
  out.add(Clause(text.substring(last), ''));
  return out.where((c) => c.text.trim().isNotEmpty || c.sep.trim().isNotEmpty).toList();
}

// ---------- DSA ----------

final _dsaWord = _r(r'\b(dsa|leetcode|leet code|launchpad|codeforces|coding practice|competitive programming|cp)\b');
final _problemWord = _r(r'\b(problems?|questions?|qs|sawal|sawaal|prashn)\b');
final _examWord = _r(r'\b(quiz|midsem|mid sem|compre|lab|test|exam|assignment|lecture|class|tut|tutorial)\b');

bool isDsaClause(String s, List<Course> courses, {bool force = false}) {
  if (_examWord.hasMatch(s)) return false;
  final c = findCourseIn(s, courses);
  final mentionsDsa = _dsaWord.hasMatch(s);
  if (c != null && !mentionsDsa) return false; // "PDE ke 5 questions" is PDE practice
  if (!mentionsDsa && !(_problemWord.hasMatch(s) && (force || _past.hasMatch(s)))) return false;
  if (force) return true;
  return _past.hasMatch(s) && !_future.hasMatch(s);
}

const _topicStop = {
  'dsa', 'leetcode', 'launchpad', 'the', 'a', 'an', 'today', 'aaj', 'maine', 'i', 'did', 'solved',
  'done', 'kiya', 'kiye', 'ki', 'ke', 'ka', 'and', 'aur', 'on', 'of', 'in', 'problem', 'problems',
  'question', 'questions', 'sawal', 'practice', 'mein', 'me', 'se', 'for', 'minutes', 'hours',
};

String _topic(String s) {
  var t = s
      .replaceAll(_r(r'\b\d+\b'), ' ')
      .replaceAll(_dsaWord, ' ')
      .replaceAll(_past, ' ')
      .replaceAll(_r(r'\b(hours?|hrs?|ghante|ghanta|minutes?|mins?)\b'), ' ');
  var m = _r(r'\b(?:on|topic|of)\s+([a-z][a-z +&/\-]{1,40})').firstMatch(t);
  m ??= _r(r'\b([a-z][a-z +&/\-]{1,40}?)\s+(?:pe|par|ke|ki)\s+(?:problems?|questions?|sawal|sawaal|qs)\b').firstMatch(t);
  if (m == null) return '';
  final words = m
      .group(1)!
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && !_topicStop.contains(w.toLowerCase()))
      .toList();
  if (words.isEmpty || words.length > 4) return '';
  final out = words.join(' ');
  return out[0].toUpperCase() + out.substring(1);
}

DsaDraft parseDsaClause(String s, DateTime now) {
  final day = _yesterday.hasMatch(s) ? addDays(now, -1) : now;
  final m = _r(r'\b(\d+)\s*(?:problems?|questions?|qs|sawal|sawaal|prashn)\b').firstMatch(s) ??
      _r(r'\b(?:solved|kiye|kiya|did)\s+(\d+)\b').firstMatch(s);
  return DsaDraft(
    dkey(day),
    problems: m == null ? null : int.parse(m.group(1)!),
    minutes: _minutes(s),
    topic: _topic(s),
  );
}

// ---------- daily list ----------

LogItem? _sadhanaFor(String s, List<LogItem> items, int? t, DateTime now, LogValue? amToday) {
  LogItem? am;
  LogItem? pm;
  for (final i in items) {
    if (i.id == 'sadhanaAm') am = i;
    if (i.id == 'sadhanaPm') pm = i;
  }
  if (am == null || pm == null) return am ?? pm;
  if (_morningWords.hasMatch(s)) return am;
  if (_nightWords.hasMatch(s)) return pm;
  if (t != null) {
    if (t < 15 * 60) return am;
    if (t >= 20 * 60) return pm;
    return (amToday == null || amToday.isEmpty) ? am : pm; // "the 6 pm hour belongs to the morning one"
  }
  return now.hour < 15 ? am : pm;
}

/// Values for the daily list found in one clause.
List<LogDraft> parseLogClause(
  String clause,
  List<LogItem> items,
  DateTime now, {
  bool force = false,
  LogValue? Function(String itemId, String date)? existing,
}) {
  final s = ' ${_digits(clause)} ';
  if (!force && (!_past.hasMatch(s) || _future.hasMatch(s))) return [];
  final visible = items.where((i) => !i.hidden).toList();
  final matched = <LogItem>[];
  for (final i in visible) {
    if (i.words.any((w) => _hasWord(s, w)) || _hasWord(s, i.name)) matched.add(i);
  }
  if (matched.isEmpty) return [];

  final times = _times(_stripDurations(s));
  final mins = _minutes(s);
  final out = <LogDraft>[];
  final usedSadhana = matched.any((i) => i.id == 'sadhanaAm' || i.id == 'sadhanaPm');
  final list = <LogItem>[
    for (final i in matched)
      if (i.id != 'sadhanaAm' && i.id != 'sadhanaPm') i,
  ];
  var ti = 0;

  for (final i in list) {
    final v = LogValue();
    var date = dkey(now);
    final saidYesterday = _yesterday.hasMatch(s);
    if (i.previousNight) {
      // Bedtime is kept on the evening it started.
      date = (saidYesterday || now.hour < 18) ? dkey(addDays(now, -1)) : dkey(now);
    } else if (saidYesterday) {
      date = dkey(addDays(now, -1));
    }
    switch (i.type) {
      case LogType.time:
      case LogType.timeDur:
        if (ti < times.length) {
          final t = times[ti++];
          v.t = resolveInWindow(t.h, t.m, t.ap, i.winStart, i.winEnd);
        } else if (!i.previousNight || now.hour >= 18 || now.hour < 4) {
          // No time said ("naha liya"): it happened just now.
          final nm = now.hour * 60 + now.minute;
          v.t = i.previousNight && nm < i.winStart ? nm + 1440 : nm;
        }
        if (i.type == LogType.timeDur && mins != null) v.m = mins;
        break;
      case LogType.yesno:
        v.yes = !_negative.hasMatch(s);
        if (mins != null) v.m = mins;
        break;
      case LogType.rating:
        v.n = _rating(s);
        break;
      case LogType.count:
        final m = _r(r'\b(\d+)\b').firstMatch(s);
        v.n = m == null ? 1 : int.parse(m.group(1)!);
        break;
    }
    if (!v.isEmpty) out.add(LogDraft(i.id, date, v));
  }

  if (usedSadhana) {
    int? t;
    String? ap;
    _Time? tt;
    if (ti < times.length) {
      tt = times[ti];
      ap = tt.ap;
    }
    // Decide morning or night first, then read the time inside that window.
    final rough = tt == null ? null : resolveInWindow(tt.h, tt.m, ap, 4 * 60, 27 * 60);
    final date = _yesterday.hasMatch(s) ? dkey(addDays(now, -1)) : dkey(now);
    final item = _sadhanaFor(s, visible, rough, now, existing?.call('sadhanaAm', date));
    if (item != null) {
      final v = LogValue();
      if (tt != null) {
        t = resolveInWindow(tt.h, tt.m, ap, item.winStart, item.winEnd);
      } else {
        // "sadhana ho gayi" with no time: it just ended, so it started `mins` ago.
        final nm = now.hour * 60 + now.minute;
        t = nm - (mins ?? item.targetMinutes ?? 0);
      }
      v.t = t;
      if (_negative.hasMatch(s) && tt == null && mins == null) {
        v.t = null;
      }
      if (mins != null) v.m = mins;
      if (!v.isEmpty) out.add(LogDraft(item.id, date, v));
    }
  }
  return out;
}

/// Everything in [text]: daily-list values, a DSA entry and (unless [logOnly]) tasks.
SmartResult smartParse(
  String text, {
  required DateTime now,
  List<Course> courses = const [],
  Map<String, String> vocab = const {},
  List<LogItem> items = const [],
  bool logOnly = false,
  LogValue? Function(String itemId, String date)? existing,
}) {
  final norm = normalizeSpeech(text, vocab);
  final logs = <LogDraft>[];
  DsaDraft? dsa;
  final restBuf = StringBuffer();
  for (final c in splitClauses(norm)) {
    final t = c.text.trim();
    var used = false;
    if (t.isNotEmpty) {
      if (isDsaClause(t, courses, force: logOnly && _dsaWord.hasMatch(t))) {
        final d = parseDsaClause(t, now);
        if (dsa == null) {
          dsa = d;
        } else {
          dsa.problems = (dsa.problems ?? 0) + (d.problems ?? 0);
          dsa.minutes = (dsa.minutes ?? d.minutes);
          if (dsa.topic.isEmpty) dsa.topic = d.topic;
        }
        used = true;
      } else {
        final found = parseLogClause(t, items, now, force: logOnly, existing: existing);
        if (found.isNotEmpty) {
          logs.addAll(found);
          used = true;
        }
      }
    }
    if (!used) {
      restBuf.write(c.text);
      restBuf.write(c.sep);
    } else if (c.sep.contains(RegExp(r'[.;!?।\n]'))) {
      restBuf.write('. ');
    }
  }
  final rest = restBuf.toString().trim();
  final tasks = logOnly || rest.isEmpty
      ? <Draft>[]
      : parseTasks(rest, now: now, courses: courses, vocab: const {});
  return SmartResult(tasks, logs, dsa, rest);
}
