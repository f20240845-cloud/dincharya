import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../journal_rules.dart';
import '../models.dart';
import '../store.dart';
import '../voice.dart';
import 'common.dart';
import 'log_sheets.dart';

/// The routine's "journal in five lines", one day at a time.
class ReflectView extends StatefulWidget {
  final DateTime day;
  const ReflectView({super.key, required this.day});

  @override
  State<ReflectView> createState() => _ReflectViewState();
}

class _ReflectViewState extends State<ReflectView> {
  late final Reflection r;
  late final Map<String, TextEditingController> c;
  final Map<String, FocusNode> f = {};
  Timer? _saveTimer;

  String get key => dkey(widget.day);

  @override
  void initState() {
    super.initState();
    r = Reflection.fromJson(app.reflectionOn(key).toJson());
    c = {
      'before': TextEditingController(text: r.before),
      'trigger': TextEditingController(text: r.trigger),
      'action': TextEditingController(text: r.action),
      'cost': TextEditingController(text: r.cost),
      'worked': TextEditingController(text: r.worked),
      'ifWhen': TextEditingController(text: r.ifWhen),
      'thenDo': TextEditingController(text: r.thenDo),
    };
    for (final k in c.keys) {
      f[k] = FocusNode();
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _flush(deferred: true);
    for (final x in c.values) {
      x.dispose();
    }
    for (final x in f.values) {
      x.dispose();
    }
    super.dispose();
  }

  void _changed() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), _flush);
  }

  void _flush({bool deferred = false}) {
    r.before = c['before']!.text.trim();
    r.trigger = c['trigger']!.text.trim();
    r.action = c['action']!.text.trim();
    r.cost = c['cost']!.text.trim();
    r.worked = c['worked']!.text.trim();
    r.ifWhen = c['ifWhen']!.text.trim();
    r.thenDo = c['thenDo']!.text.trim();
    final old = app.reflectionOn(key);
    if (old.toJson().toString() == r.toJson().toString()) return;
    final copy = Reflection.fromJson(r.toJson());
    final k = key;
    if (deferred) {
      // Never notify listeners while the widget tree is being torn down.
      scheduleMicrotask(() => app.saveReflection(k, copy));
    } else {
      app.saveReflection(k, copy);
    }
  }

  Future<void> _mic(String field) async {
    if (Voice.keyboardMode) {
      f[field]!.requestFocus();
      return;
    }
    final t = await listenOnce(context, prompt: 'Speak');
    if (t == null || !mounted) return;
    final cur = c[field]!.text.trim();
    c[field]!.text = cur.isEmpty ? t : '$cur $t';
    _changed();
  }

  Widget _field(String k, String label, {String? hint, int maxLines = 3}) {
    final p = Pal.of(context);
    if (label.length > 28) {
      // Long questions read better above the box than squeezed into its label.
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: p.text, fontSize: 14)),
            const SizedBox(height: 6),
            _box(k, null, hint, maxLines),
          ],
        ),
      );
    }
    return Padding(padding: const EdgeInsets.only(bottom: 10), child: _box(k, label, hint, maxLines));
  }

  Widget _box(String k, String? label, String? hint, int maxLines) {
    return TextField(
        controller: c[k],
        focusNode: f[k],
        minLines: 1,
        maxLines: maxLines,
        textCapitalization: TextCapitalization.sentences,
        onChanged: (_) => _changed(),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          suffixIcon: IconButton(
            tooltip: 'Speak',
            icon: Icon(Voice.keyboardMode ? Icons.keyboard_voice : Icons.mic_none),
            onPressed: () => _mic(k),
          ),
        ),
    );
  }

  Widget _card(BuildContext context, String title, Color color, List<Widget> children, {String? help}) {
    final p = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: AccentCard(
        accent: color,
        background: p.card,
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 4),
        radius: 14,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: color, fontSize: 13.5, fontWeight: FontWeight.w700)),
            if (help != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(help, style: TextStyle(color: p.muted, fontSize: 12.5)),
              ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }

  String _status(String id) {
    final i = app.logItem(id);
    if (i == null) return '—';
    final k = logKeyFor(i, widget.day);
    final s = app.logState(i, k);
    final v = app.logValue(id, k);
    if (v == null || v.isEmpty) return s == LogState.missed ? 'missed' : 'not filled';
    return '${logSummary(i, v)}${s == LogState.late ? ' (late)' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final bed = app.logValue('slept', dkey(addDays(widget.day, -1)))?.t;
        final wake = app.logValue('woke', key)?.t;
        final triggers = app.pastTriggers().take(6).toList();
        final yesterday = app.reflectionOn(dkey(addDays(widget.day, -1)));
        return ListView(
          padding: const EdgeInsets.only(top: 14, bottom: 110),
          children: [
            if (yesterday.hasPlan)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('Yesterday you planned: if ${yesterday.ifWhen}, I will ${yesterday.thenDo}.',
                      style: TextStyle(color: p.text, fontSize: 14, height: 1.35)),
                ),
              ),
            _card(context, '1 · Sleep', const Color(0xFF7986CB), [
              Text('Slept at ${bed == null ? '____' : fmtClock(bed)}, woke at ${wake == null ? '____' : fmtClock(wake)}.',
                  style: TextStyle(color: p.text, fontSize: 15)),
              const SizedBox(height: 8),
              Text('Filled from the daily list.', style: TextStyle(color: p.muted, fontSize: 12)),
              const SizedBox(height: 8),
            ]),
            _card(context, '2 · Sadhana, morning and night', const Color(0xFFF49A2C), [
              Text('Morning: ${_status('sadhanaAm')}   ·   Night: ${_status('sadhanaPm')}',
                  style: TextStyle(color: p.text, fontSize: 15)),
              const SizedBox(height: 10),
              _field('before', 'What was I doing in the ten minutes before?',
                  hint: 'Especially if one was late or missed'),
            ]),
            _card(
              context,
              '3 · Something I repeated that I want to stop',
              const Color(0xFFEF6B6B),
              [
                _field('trigger', 'The trigger', hint: 'Phone in bed, skipped the alarm…', maxLines: 2),
                if (triggers.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final t in triggers)
                          ActionChip(
                            label: Text(t),
                            onPressed: () {
                              c['trigger']!.text = t;
                              _changed();
                            },
                          ),
                      ],
                    ),
                  ),
                _field('action', 'What I did'),
                _field('cost', 'What it cost'),
              ],
              help: 'Use the same words for the same trigger, so the Sunday review can count it.',
            ),
            _card(context, '4 · Something that worked, and why', kDone, [
              _field('worked', 'What worked'),
            ]),
            _card(
              context,
              '5 · Plan for tomorrow',
              const Color(0xFF8AB4F8),
              [
                _field('ifWhen', 'If … happens tomorrow', maxLines: 2),
                _field('thenDo', 'I will …', maxLines: 2),
              ],
              help: 'Your routine says: write this line with the right hand.',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.calendar_view_week),
                label: const Text('Weekly review'),
                onPressed: () =>
                    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ReviewPage(anyDay: widget.day))),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------- weekly review ----------------

class ReviewPage extends StatefulWidget {
  final DateTime anyDay;
  const ReviewPage({super.key, required this.anyDay});

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  late DateTime monday = weekStart(widget.anyDay);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final days = [for (var i = 0; i < 7; i++) addDays(monday, i)];
        final from = dkey(days.first);
        final until = dkey(days.last);
        final counts = app.triggerCounts(from, until);
        final worked = <String>[];
        final plans = <String>[];
        final keep = <String>[];
        for (final d in days) {
          final r = app.reflectionOn(dkey(d));
          if (r.worked.isNotEmpty) worked.add('${wdShort[d.weekday - 1]}: ${r.worked}');
          if (r.hasPlan) plans.add('${wdShort[d.weekday - 1]}: if ${r.ifWhen}, I will ${r.thenDo}');
          for (final b in app.journalOn(dkey(d))) {
            if (b.star) keep.add('${wdShort[d.weekday - 1]}: ${b.text}');
          }
        }
        final focus = app.settings.focusPattern;
        return Scaffold(
          appBar: AppBar(
            title: Text('Week of ${monday.day} ${monShort[monday.month - 1]}'),
            actions: [
              IconButton(
                tooltip: 'Previous week',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(() => monday = addDays(monday, -7)),
              ),
              IconButton(
                tooltip: 'Next week',
                icon: const Icon(Icons.chevron_right),
                onPressed: () => setState(() => monday = addDays(monday, 7)),
              ),
              IconButton(
                tooltip: 'Ask ChatGPT / Claude',
                icon: const Icon(Icons.ios_share),
                onPressed: () => SharePlus.instance.share(ShareParams(text: weekPrompt(monday))),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                    'Your routine: on Sunday at noon, read the seven days, count which trigger comes up most, '
                    'and work on that one only.',
                    style: TextStyle(color: p.muted, fontSize: 13.5, height: 1.4)),
              ),
              const SectionTitle('The seven days'),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: DataTable(
                  headingRowHeight: 36,
                  dataRowMinHeight: 36,
                  dataRowMaxHeight: 40,
                  columnSpacing: 16,
                  columns: const [
                    DataColumn(label: Text('Day')),
                    DataColumn(label: Text('Woke')),
                    DataColumn(label: Text('Slept')),
                    DataColumn(label: Text('Sleep')),
                    DataColumn(label: Text('Sadhana')),
                    DataColumn(label: Text('DSA')),
                    DataColumn(label: Text('Tasks')),
                  ],
                  rows: [
                    for (final d in days) _dayRow(context, d),
                  ],
                ),
              ),
              const SectionTitle('Triggers this week'),
              if (counts.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('No triggers written this week. Fill "Reflect" each day.',
                      style: TextStyle(color: p.muted, fontSize: 14)),
                )
              else
                for (var i = 0; i < counts.length; i++)
                  ListTile(
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: i == 0 ? kMissed.withValues(alpha: 0.25) : p.card2,
                      child: Text('${counts[i].value}',
                          style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                    title: Text(counts[i].key),
                    subtitle: i == 0 ? const Text('Most frequent: work on this one only') : null,
                    trailing: TextButton(
                      onPressed: () {
                        app.settings.focusPattern = counts[i].key;
                        app.settings.focusSince = dkey(clockNow());
                        app.touch();
                        toast(context, 'Focus for this week: ${counts[i].key}');
                      },
                      child: Text(focus == counts[i].key ? 'Focus ✓' : 'Focus'),
                    ),
                  ),
              if (focus.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Current focus: $focus', style: TextStyle(color: p.text, fontSize: 14)),
                      ),
                      TextButton(
                        onPressed: () {
                          app.settings.focusPattern = '';
                          app.touch();
                        },
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                ),
              _list(context, 'What worked', worked),
              _list(context, 'If–then plans', plans),
              _list(context, 'Keep in mind (highlighted notes)', keep),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: FilledButton.icon(
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Ask ChatGPT / Claude about this week'),
                  onPressed: () => SharePlus.instance.share(ShareParams(text: weekPrompt(monday))),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Text('Shares the week as text with a question at the top. Pick ChatGPT or Claude in the share menu.',
                    style: TextStyle(color: p.muted, fontSize: 12.5)),
              ),
            ],
          ),
        );
      },
    );
  }

  DataRow _dayRow(BuildContext context, DateTime d) {
    final key = dkey(d);
    final wake = app.logValue('woke', key)?.t;
    final bed = app.logValue('slept', key)?.t;
    final sleep = app.sleepMinutes(d);
    final am = app.logValue('sadhanaAm', key);
    final pm = app.logValue('sadhanaPm', key);
    final dsa = app.dsaOn(key);
    final score = app.dayScore(key);
    String mark(LogValue? v) => (v == null || v.isEmpty) ? '–' : '✓';
    return DataRow(cells: [
      DataCell(Text('${wdShort[d.weekday - 1]} ${d.day}')),
      DataCell(Text(wake == null ? '–' : fmtClock(wake))),
      DataCell(Text(bed == null ? '–' : fmtClock(bed))),
      DataCell(Text(sleep == null ? '–' : fmtDur(sleep))),
      DataCell(Text('${mark(am)} / ${mark(pm)}')),
      DataCell(Text(dsa == null || !dsa.any ? '–' : (dsa.problems > 0 ? '${dsa.problems}' : '✓'))),
      DataCell(Text(score == null ? '–' : '${(score * 100).round()}%')),
    ]);
  }

  Widget _list(BuildContext context, String title, List<String> items) {
    final p = Pal.of(context);
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title),
        for (final t in items)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('• $t', style: TextStyle(color: p.text, fontSize: 14, height: 1.35)),
          ),
      ],
    );
  }
}

// ---------------- text for sharing ----------------

String _dayLines(DateTime d) {
  final key = dkey(d);
  final b = StringBuffer();
  final items = app.visibleLogItems;
  final parts = <String>[];
  for (final i in items) {
    final k = logKeyFor(i, d);
    final v = app.logValue(i.id, k);
    if (v == null || v.isEmpty) continue;
    final target = app.targetFor(i, parseKey(k));
    final st = app.logState(i, k);
    parts.add('${i.previousNight ? '${i.name} (night before)' : i.name} ${logSummary(i, v)}'
        '${target != null && i.hasTime ? ' (routine ${fmtClock(target)}${st == LogState.late ? ', late' : ''})' : ''}');
  }
  final sleep = app.sleepMinutes(d);
  if (sleep != null) parts.add('sleep ${fmtDur(sleep)}');
  if (parts.isNotEmpty) b.writeln('- ${parts.join('; ')}');
  final dsa = app.dsaOn(key);
  if (dsa != null && dsa.any) {
    b.writeln('- DSA: done${dsa.problems > 0 ? ', ${dsa.problems} problems' : ''}'
        '${dsa.minutes > 0 ? ', ${fmtDur(dsa.minutes)}' : ''}${dsa.topic.isNotEmpty ? ' (${dsa.topic})' : ''}');
  } else if (key.compareTo(dkey(clockNow())) <= 0) {
    b.writeln('- DSA: not done');
  }
  final tasks = app.tasksOn(key);
  if (tasks.isNotEmpty) {
    final done = tasks.where((t) => t.status == TaskStatus.done).length;
    b.writeln('- Tasks: $done of ${tasks.length} fully done');
  }
  final r = app.reflectionOn(key);
  if (r.before.isNotEmpty) b.writeln('- Ten minutes before sadhana: ${r.before}');
  if (r.trigger.isNotEmpty || r.action.isNotEmpty) {
    b.writeln('- Pattern to stop: trigger "${r.trigger}", did "${r.action}", cost "${r.cost}"');
  }
  if (r.worked.isNotEmpty) b.writeln('- What worked: ${r.worked}');
  if (r.hasPlan) b.writeln('- Plan: if ${r.ifWhen}, I will ${r.thenDo}');
  final notes = app.journalOn(key);
  if (notes.isNotEmpty) b.writeln('- Notes: ${notes.map((n) => n.text).join(' ')}');
  return b.toString();
}

/// One day as plain text, for WhatsApp, ChatGPT and so on.
String dayAsText(DateTime d) {
  final notes = app.journalOn(dkey(d));
  final b = StringBuffer();
  b.writeln('${wdLong[d.weekday - 1]}, ${d.day} ${monLong[d.month - 1]} ${d.year}');
  b.write(_dayLines(d));
  if (notes.isNotEmpty) {
    b.writeln();
    b.writeln(journalAsText(d, notes));
  }
  return b.toString().trim();
}

/// The week with a question on top, ready to paste into ChatGPT or Claude.
String weekPrompt(DateTime monday) {
  final sunday = addDays(monday, 6);
  final b = StringBuffer();
  b.writeln('This is my journal for ${monday.day} ${monShort[monday.month - 1]} to ${sunday.day} '
      '${monShort[sunday.month - 1]} ${sunday.year}. I am a student trying to keep a routine: lights out '
      'at 11 pm, up at 6, bath then sadhana every morning and night, and DSA practice every day.');
  b.writeln('Please: 1) find the patterns I keep repeating and what triggers them, 2) tell me which one '
      'costs me the most, 3) give me one concrete if-then plan for next week. Be direct.');
  b.writeln();
  for (var i = 0; i < 7; i++) {
    final d = addDays(monday, i);
    final lines = _dayLines(d);
    if (lines.trim().isEmpty) continue;
    b.writeln('${wdShort[d.weekday - 1]} ${d.day} ${monShort[d.month - 1]}');
    b.write(lines);
    b.writeln();
  }
  return b.toString().trim();
}
