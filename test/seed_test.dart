import 'package:dincharya/models.dart';
import 'package:dincharya/seed_data.dart';
import 'package:dincharya/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3-2 semester is added once, merged with what is there', () {
    final s = AppState();
    // Something from last semester already in the app.
    s.courses = [Course(id: 'old', name: 'Digital Design', abbrs: ['DD'])];
    s.slots = [ClassSlot(id: 's', courseId: 'old', weekday: 2, startMin: 600, endMin: 650)];
    s.courses.add(Course(id: 'mine', name: 'DBMS', abbrs: []));

    expect(s.applySeeds(DateTime(2026, 12, 28, 1)), isTrue);
    expect(s.applySeeds(DateTime(2026, 12, 28, 1)), isFalse);

    // DBMS was merged into the existing course, not duplicated.
    expect(s.courses.where((c) => c.name == 'DBMS' || c.name == 'Database Systems').length, 1);
    expect(s.courses.length, 2 + 5);
    expect(s.courseById('mine')!.abbrs, contains('CS F212'));

    // Last semester's class stops before 3-2 starts.
    expect(s.slots.first.until, previousClassesUntil);
    expect(s.classesOn(DateTime(2027, 1, 12)).every((c) => c.from == sem32ClassesFrom), isTrue);

    // Tuesday 12 Jan: DSA lecture, FA, PDE, DSA lab, PDE tutorial.
    final tue = s.classesOn(DateTime(2027, 1, 12));
    expect(tue.length, 5);
    expect(tue.map((c) => c.startMin).toList(), [600, 660, 720, 840, 1020]);

    // Mid-sem week has no classes.
    expect(s.classesOn(DateTime(2027, 3, 9)), isEmpty);

    // Routine runs from 7 Jan.
    expect(s.routineOn(DateTime(2027, 1, 12)), isNotEmpty);
    expect(s.routineOn(DateTime(2026, 12, 29)), isEmpty);
    expect(s.routineTag(DateTime(2027, 1, 12), 'wake')!.startMin, 360);
    expect(s.routineTag(DateTime(2027, 1, 16), 'wake')!.startMin, 420);
    expect(s.routineTag(DateTime(2027, 1, 12), 'lights')!.endMin, 1380);

    // Exams and their study tasks.
    final exams = s.tasks.where((t) => t.cat == Cat.midsem || t.cat == Cat.compre).toList();
    expect(exams.length, 12);
    expect(s.tasks.where((t) => t.linkedTo != null).length, 12);
    expect(exams.firstWhere((t) => t.date == '2027-03-07').title, 'DSA Midsem');

    // Sleep shift from tonight.
    expect(s.tasks.where((t) => t.title.startsWith('In bed by 12')).length, 3);
    expect(s.tasks.any((t) => t.title.startsWith('Registration')), isTrue);

    // Daily list rows.
    expect(s.logItems.map((i) => i.id), containsAll(['woke', 'slept', 'sadhanaAm', 'sadhanaPm']));
  });

  test('sleep shift skips nights already past', () {
    final s = AppState();
    s.applySeeds(DateTime(2027, 1, 3, 10));
    expect(s.tasks.where((t) => t.title.startsWith('In bed by 12')), isEmpty);
    expect(s.tasks.any((t) => t.date == '2027-01-03' && t.title.startsWith('Lights out')), isTrue);
  });

  test('daily list states follow the routine', () {
    final s = AppState();
    s.applySeeds(DateTime(2026, 12, 28, 1));
    final woke = s.logItem('woke')!;
    s.logs['2027-01-12'] = {'woke': LogValue(t: 6 * 60 + 10)};
    expect(s.logState(woke, '2027-01-12'), LogState.onTime);
    s.logs['2027-01-13'] = {'woke': LogValue(t: 7 * 60)};
    expect(s.logState(woke, '2027-01-13'), LogState.late);
    // Saturday: the routine wakes at 7, so 7:05 is on time.
    s.logs['2027-01-16'] = {'woke': LogValue(t: 7 * 60 + 5)};
    expect(s.logState(woke, '2027-01-16'), LogState.onTime);
    s.logs['2027-01-11'] = {'slept': LogValue(t: 23 * 60 + 50)};
    s.logs['2027-01-12']!['woke'] = LogValue(t: 6 * 60);
    expect(s.sleepMinutes(DateTime(2027, 1, 12)), 6 * 60 + 10);
  });

  test('DSA streaks', () {
    final s = AppState();
    for (final d in ['2027-01-10', '2027-01-11', '2027-01-12']) {
      s.dsa[d] = DsaDay(date: d, done: true, problems: 2);
    }
    s.dsa['2027-01-08'] = DsaDay(date: '2027-01-08', done: true);
    expect(s.dsaStreak(DateTime(2027, 1, 12)), 3);
    expect(s.dsaStreak(DateTime(2027, 1, 13)), 3);
    expect(s.dsaBestStreak(), 3);
    expect(s.dsaProblems('2027-01-11', '2027-01-17'), 4);
  });
}
