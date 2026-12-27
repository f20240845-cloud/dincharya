import 'package:dincharya/log_parser.dart';
import 'package:dincharya/models.dart';
import 'package:dincharya/parser.dart';
import 'package:dincharya/seed_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Tuesday 12 January 2027, 9:00 AM
  final now = DateTime(2027, 1, 12, 9, 0);
  final items = defaultLogItems();
  final courses = [
    Course(id: 'dd', name: 'Digital Design', abbrs: ['DD']),
    Course(id: 'dbms', name: 'Database Systems', abbrs: ['DBMS', 'DB']),
    Course(id: 'dsa', name: 'Data Structures and Algorithms', abbrs: ['DSA']),
    Course(id: 'mup', name: 'Microprocessors and Interfacing', abbrs: ['MuP']),
  ];

  SmartResult p(String t, {bool logOnly = false, DateTime? at}) =>
      smartParse(t, now: at ?? now, courses: courses, items: items, logOnly: logOnly);

  LogDraft? find(SmartResult r, String id) {
    for (final l in r.logs) {
      if (l.itemId == id) return l;
    }
    return null;
  }

  test('hinglish wake and sadhana', () {
    final r = p('6:15 pe utha, 7 baje sadhana ki 50 minute');
    final w = find(r, 'woke')!;
    expect(w.value.t, 6 * 60 + 15);
    expect(w.date, '2027-01-12');
    final s = find(r, 'sadhanaAm')!;
    expect(s.value.t, 7 * 60);
    expect(s.value.m, 50);
    expect(r.tasks, isEmpty);
  });

  test('bedtime goes on the evening it started', () {
    final r = p('raat 12:30 baje soya tha');
    final s = find(r, 'slept')!;
    expect(s.date, '2027-01-11');
    expect(s.value.t, 24 * 60 + 30);
  });

  test('DSA in hinglish', () {
    final r = p('aaj DSA ke 3 question kiye arrays pe 1 ghanta');
    expect(r.dsa, isNotNull);
    expect(r.dsa!.problems, 3);
    expect(r.dsa!.minutes, 60);
    expect(r.dsa!.date, '2027-01-12');
    expect(r.tasks, isEmpty);
  });

  test('DSA in english with a topic', () {
    final r = p('solved 2 problems on recursion');
    expect(r.dsa!.problems, 2);
    expect(r.dsa!.topic, 'Recursion');
  });

  test('a log entry and a task in one go', () {
    final r = p('woke up at 6:20 and DD quiz tomorrow at 5 pm');
    expect(find(r, 'woke')!.value.t, 6 * 60 + 20);
    expect(r.tasks.length, 1);
    expect(r.tasks.first.cat, Cat.quiz);
    expect(r.tasks.first.courseId, 'dd');
    expect(dkey(r.tasks.first.date), '2027-01-13');
    expect(r.tasks.first.startMin, 17 * 60);
  });

  test('future plans stay tasks', () {
    final r = p('kal subah 7 baje sadhana karni hai');
    expect(r.logs, isEmpty);
    expect(r.tasks.length, 1);
    expect(dkey(r.tasks.first.date), '2027-01-13');
    expect(r.tasks.first.startMin, 7 * 60);
  });

  test('devanagari wake', () {
    final r = p('मैं 6 बजे उठा');
    expect(find(r, 'woke')!.value.t, 6 * 60);
  });

  test('night sadhana from the daily list mic', () {
    final r = p('night sadhana at 10:15 for 30 minutes', logOnly: true, at: DateTime(2027, 1, 12, 23));
    final s = find(r, 'sadhanaPm')!;
    expect(s.value.t, 22 * 60 + 15);
    expect(s.value.m, 30);
  });

  test('bath just now and mood', () {
    final r = p('naha liya. mood achha hai', logOnly: true, at: DateTime(2027, 1, 12, 6, 35));
    expect(find(r, 'bath')!.value.t, 6 * 60 + 35);
    expect(find(r, 'mood')!.value.n, 4);
  });

  test('course abbreviation spoken in devanagari', () {
    final d = parseTasks('डीबीएमएस लैब टेस्ट शुक्रवार', now: now, courses: courses);
    expect(d.length, 1);
    expect(d.first.courseId, 'dbms');
    expect(d.first.cat, Cat.labTest);
    expect(dkey(d.first.date), '2027-01-15');
  });

  test('hindi half hours', () {
    final d = parseTasks('kal saadhe 7 baje gym', now: now, courses: courses);
    expect(d.first.startMin, 7 * 60 + 30);
    final e = parseTasks('kal subah 7 bajkar 45 minute pe walk', now: now, courses: courses);
    expect(e.first.startMin, 7 * 60 + 45);
  });

  test('window resolution', () {
    expect(resolveInWindow(6, 0, null, 3 * 60, 13 * 60), 6 * 60);
    expect(resolveInWindow(11, 30, null, 20 * 60, 29 * 60), 23 * 60 + 30);
    expect(resolveInWindow(1, 0, null, 20 * 60, 29 * 60), 25 * 60);
    expect(resolveInWindow(10, 0, 'pm', 15 * 60, 27 * 60), 22 * 60);
  });

  test('roadmap weeks', () {
    expect(roadmapWeekFor(DateTime(2026, 12, 28))!.week, 1);
    expect(roadmapWeekFor(DateTime(2027, 1, 12))!.week, 3);
    expect(roadmapWeekFor(DateTime(2027, 3, 10))!.phase, 'Exams');
    expect(roadmapWeekFor(DateTime(2027, 8, 10)), isNull);
    expect(dsaRoadmap.fold<int>(0, (a, w) => a + w.planned), 462);
  });
}
