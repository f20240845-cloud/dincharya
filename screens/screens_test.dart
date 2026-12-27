// Renders the main screens to PNG files (screens/goldens/) so they can be checked
// without a phone. Run: flutter test screens/screens_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dincharya/main.dart';
import 'package:dincharya/models.dart';
import 'package:dincharya/seed_data.dart';
import 'package:dincharya/store.dart';
import 'package:dincharya/ui/more_page.dart';
import 'package:dincharya/ui/voice_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const shotKey = ValueKey('shot');

Future<void> loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return;
  final roboto = FontLoader('Roboto');
  final icons = FontLoader('MaterialIcons');
  for (final f in dir.listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last.toLowerCase();
    final data = f.readAsBytes().then((b) => ByteData.view(b.buffer));
    if (name.startsWith('roboto') && name.endsWith('.ttf') && !name.contains('italic')) {
      roboto.addFont(data);
    } else if (name.startsWith('materialicons') && !name.contains('outlined') && !name.contains('round') &&
        !name.contains('sharp')) {
      icons.addFont(data);
    }
  }
  await roboto.load();
  await icons.load();
}

void fillData() {
  testNow = DateTime(2027, 1, 12, 9, 20);
  app.courses = [];
  app.slots = [];
  app.tasks = [];
  app.routine = [];
  app.logItems = [];
  app.dsa = {};
  app.logs = {};
  app.reflections = {};
  app.journal = {};
  app.settings = Settings();
  app.applySeeds(DateTime(2026, 12, 28, 1));
  final today = dateOnly(clockNow());
  final y = addDays(today, -1);
  final dd = app.courses.firstWhere((c) => c.short == 'DSA');
  app.tasks.add(Task(id: 'a', title: 'DSA lab sheet 1', date: dkey(today), startMin: 16 * 60 + 50, durationMin: 40,
      cat: Cat.assignment, courseId: dd.id));
  app.tasks.add(Task(id: 'b', title: 'Call home', date: dkey(today), cat: Cat.social, status: TaskStatus.done));
  app.tasks.add(Task(id: 'c', title: 'Buy a warm jacket', date: dkey(today), cat: Cat.errand, status: TaskStatus.partial));
  app.logs = {
    dkey(addDays(today, -2)): {'slept': LogValue(t: 23 * 60 + 20)},
    dkey(y): {
      'slept': LogValue(t: 24 * 60 + 25),
      'woke': LogValue(t: 6 * 60 + 40),
      'bath': LogValue(t: 7 * 60),
      'sadhanaAm': LogValue(t: 7 * 60 + 10, m: 45),
      'sadhanaPm': LogValue(t: 22 * 60 + 15, m: 30),
      'hand': LogValue(yes: true),
      'mood': LogValue(n: 3),
    },
    dkey(today): {
      'woke': LogValue(t: 6 * 60 + 5),
      'bath': LogValue(t: 6 * 60 + 20),
      'sadhanaAm': LogValue(t: 6 * 60 + 45, m: 50),
    },
  };
  for (var i = 1; i <= 14; i++) {
    final d = addDays(today, -i);
    if (i % 4 == 0) continue;
    app.dsa[dkey(d)] = DsaDay(date: dkey(d), done: true, problems: (i * 7) % 5, minutes: 50, topic: 'Arrays');
    app.logs.putIfAbsent(dkey(d), () => {})['woke'] = LogValue(t: 6 * 60 + (i * 13) % 50);
    app.logs[dkey(d)]!['sadhanaAm'] = LogValue(t: 6 * 60 + 45, m: 45);
  }
  app.reflections = {
    dkey(y): Reflection(
      trigger: 'phone in bed',
      action: 'scrolled reels for 40 minutes',
      cost: 'slept at 12:25, late bath',
      worked: 'leaving the library at 10:35',
      ifWhen: 'I reach the room and want something fun',
      thenDo: 'wash and do sadhana first',
    ),
    dkey(addDays(today, -3)): Reflection(trigger: 'phone in bed'),
  };
  app.journal = {
    dkey(today): [
      JournalBlock(id: 'j1', section: JSection.learnings, text: 'I learned that DSA at nine is easier after a bath.'),
      JournalBlock(id: 'j2', section: JSection.mistakes, text: 'Next time keep the phone outside the bed.', star: true),
    ],
  };
  app.manifests = [Manifestation(id: 'm1', text: 'I keep my word to myself.', created: dkey(today), pinned: true)];
}

Future<void> shot(WidgetTester tester, String name) async {
  await tester.pump(const Duration(milliseconds: 600));
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(shotKey));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final f = File('screens/goldens/$name.png');
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> tapText(WidgetTester tester, String t) async {
  await tester.tap(find.text(t).last, warnIfMissed: false);
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(loadFonts);

  testWidgets('screens', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final old = FlutterError.onError;
    final problems = <String>[];
    FlutterError.onError = (d) => problems.add(d.exceptionAsString());
    addTearDown(() => FlutterError.onError = old);

    fillData();
    await tester.pumpWidget(const RepaintBoundary(key: shotKey, child: DincharyaApp()));
    await tester.pump(const Duration(milliseconds: 500));
    await shot(tester, '01_calendar_week');

    // Day view: tap the Tuesday header.
    await tapText(tester, '12');
    await shot(tester, '02_calendar_day');

    await tapText(tester, 'Today');
    await shot(tester, '03_today');
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pump(const Duration(milliseconds: 500));
    await shot(tester, '04_today_scrolled');

    await tapText(tester, 'Journal');
    await shot(tester, '05_journal_daily_list');
    await tapText(tester, 'Reflect');
    await shot(tester, '06_journal_reflect');
    await tapText(tester, 'Notes');
    await shot(tester, '07_journal_notes');

    await tapText(tester, 'Progress');
    await shot(tester, '08_progress_dsa');
    await tester.drag(find.byType(ListView).first, const Offset(0, -650));
    await tester.pump(const Duration(milliseconds: 500));
    await shot(tester, '09_progress_dsa_roadmap');
    await tapText(tester, 'Habits');
    await shot(tester, '10_progress_habits');

    await tapText(tester, 'More');
    await shot(tester, '11_more');
    await tapText(tester, 'Daily routine');
    await shot(tester, '12_routine');
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 500));
    await tapText(tester, 'Timetable');
    await shot(tester, '13_timetable');
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 500));
    await tapText(tester, 'Settings');
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pump(const Duration(milliseconds: 500));
    await shot(tester, '14_settings_speech');
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 500));

    await tapText(tester, 'Today');
    final ctx = tester.element(find.byType(Scaffold).first);
    showVoiceSheet(ctx,
        initialText: '6:15 pe utha, 7 baje sadhana ki 50 minute. aaj DSA ke 3 question kiye. '
            'DBMS lab test next Saturday at 10 and kal shaam 6 baje gym');
    await tester.pump(const Duration(milliseconds: 800));
    await shot(tester, '15_voice_sheet');

    // Write out any layout problems found while rendering.
    File('screens/goldens/problems.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync(problems.toSet().join('\n\n'));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    testNow = null;
    // Keep the routine page import used.
    expect(const RoutinePage(), isNotNull);
    expect(dsaRoadmap, isNotEmpty);
  });
}
