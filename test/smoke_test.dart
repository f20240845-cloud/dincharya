import 'package:dincharya/main.dart';
import 'package:dincharya/models.dart';
import 'package:dincharya/seed_data.dart';
import 'package:dincharya/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('every tab and sub-tab builds with data in it', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    // The test font is much wider than a real one, so ignore pure overflow warnings.
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exceptionAsString().contains('overflowed')) return;
      old?.call(d);
    };
    addTearDown(() => FlutterError.onError = old);

    testNow = DateTime(2027, 1, 12, 9, 20);
    addTearDown(() => testNow = null);
    app.courses = [];
    app.slots = [];
    app.tasks = [];
    app.routine = [];
    app.logItems = [];
    app.settings = Settings();
    app.applySeeds(DateTime(2026, 12, 28, 1));

    final today = dateOnly(clockNow());
    app.tasks.add(Task(id: 't2', title: 'Revise K-maps', date: dkey(today), startMin: 17 * 60 + 30, cat: Cat.study,
        status: TaskStatus.partial));
    app.tasks.add(Task(id: 't3', title: 'Buy groceries', date: dkey(today), cat: Cat.errand, status: TaskStatus.done));
    app.journal = {
      dkey(today): [
        JournalBlock(id: 'j1', section: JSection.learnings, text: 'I learned to start early.'),
        JournalBlock(id: 'j2', section: JSection.mistakes, text: 'Next time revise daily.', star: true),
      ],
    };
    app.logs = {
      dkey(addDays(today, -1)): {'slept': LogValue(t: 23 * 60 + 40)},
      dkey(today): {'woke': LogValue(t: 6 * 60 + 5), 'sadhanaAm': LogValue(t: 6 * 60 + 45, m: 50)},
    };
    app.dsa = {dkey(addDays(today, -1)): DsaDay(date: dkey(addDays(today, -1)), done: true, problems: 3, topic: 'Arrays')};
    app.reflections = {
      dkey(addDays(today, -1)): Reflection(trigger: 'phone in bed', ifWhen: 'I reach the room', thenDo: 'wash and sadhana first'),
    };
    app.manifests = [Manifestation(id: 'm1', text: 'I finish what I start.', created: dkey(today))];
    expect(defaultLogItems().length, app.logItems.length);

    await tester.pumpWidget(const DincharyaApp());
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Calendar'), findsWidgets);

    for (final label in ['Today', 'Journal', 'Progress', 'More', 'Calendar']) {
      await tester.tap(find.text(label).last);
      await tester.pump(const Duration(milliseconds: 400));
    }

    // Journal sub-tabs.
    await tester.tap(find.text('Journal').last);
    await tester.pump(const Duration(milliseconds: 400));
    for (final t in ['Reflect', 'Notes', 'Daily list']) {
      await tester.tap(find.text(t).last);
      await tester.pump(const Duration(milliseconds: 600));
    }

    // Progress segments.
    await tester.tap(find.text('Progress').last);
    await tester.pump(const Duration(milliseconds: 400));
    for (final t in ['Tasks', 'Habits', 'DSA']) {
      await tester.tap(find.text(t).last);
      await tester.pump(const Duration(milliseconds: 400));
    }

    // Dispose the tree so the calendar's clock timer is cancelled.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
