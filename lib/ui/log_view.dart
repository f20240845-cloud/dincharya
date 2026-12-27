import 'package:flutter/material.dart';

import '../log_parser.dart';
import '../models.dart';
import '../seed_data.dart';
import '../store.dart';
import '../voice.dart';
import 'common.dart';
import 'log_sheets.dart';

/// The daily list: when you woke and slept, bath, both sadhanas, DSA, hand practice, mood.
class LogView extends StatefulWidget {
  final DateTime day;
  const LogView({super.key, required this.day});

  @override
  State<LogView> createState() => _LogViewState();
}

class _LogViewState extends State<LogView> {
  bool listening = false;

  Future<void> _speak() async {
    String? text;
    if (Voice.keyboardMode) {
      text = await _typeDialog();
    } else {
      setState(() => listening = true);
      text = await listenOnce(context, prompt: 'Woke up at…, sadhana at…, DSA…');
      if (!mounted) return;
      setState(() => listening = false);
    }
    if (text == null || text.trim().isEmpty || !mounted) return;
    _apply(text);
  }

  Future<String?> _typeDialog() {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Speak or type your day'),
        content: TextField(
          controller: c,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'Tap the mic on your keyboard'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Fill in')),
        ],
      ),
    );
  }

  void _apply(String text) {
    final isToday = sameDay(widget.day, clockNow());
    // Speaking about a past day: read times as if it were that day's evening.
    final now = isToday ? clockNow() : DateTime(widget.day.year, widget.day.month, widget.day.day, 22);
    final r = smartParse(
      text,
      now: now,
      courses: app.courses,
      vocab: app.vocab,
      items: app.logItems,
      logOnly: true,
      existing: (id, date) => app.logValue(id, date),
    );
    if (r.logs.isEmpty && r.dsa == null) {
      toast(context, 'Did not catch a daily-list item. Try "woke up at 6:15, sadhana at 7 for 50 minutes".');
      return;
    }
    // Keep what was there so the change can be undone.
    final before = <String, LogValue?>{
      for (final l in r.logs) '${l.itemId}|${l.date}': app.logValue(l.itemId, l.date),
    };
    final dsaBefore = r.dsa == null ? null : app.dsaOn(r.dsa!.date);
    final dsaBeforeCopy = dsaBefore == null ? null : DsaDay.fromJson(dsaBefore.toJson());
    app.commitSmart(const [], r.logs, r.dsa);
    final names = <String>[
      for (final l in r.logs) app.logItem(l.itemId)?.name ?? l.itemId,
      if (r.dsa != null) 'DSA',
    ];
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Filled in: ${names.join(', ')}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            before.forEach((k, v) {
              final parts = k.split('|');
              app.setLog(parts[0], parts[1], v);
            });
            if (r.dsa != null) {
              if (dsaBeforeCopy == null) {
                app.saveDsa(DsaDay(date: r.dsa!.date));
              } else {
                app.saveDsa(dsaBeforeCopy);
              }
            }
          },
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final day = widget.day;
        final items = app.visibleLogItems;
        final sleep = app.sleepMinutes(day);
        final bed = app.logValue('slept', dkey(addDays(day, -1)))?.t;
        final wake = app.logValue('woke', dkey(day))?.t;
        final tonight = app.logValue('slept', dkey(day))?.t;
        final dsaIdx = items.indexWhere((i) => i.id == 'sadhanaAm');
        final rows = <Widget>[];
        for (var k = 0; k < items.length; k++) {
          rows.add(_row(context, items[k]));
          if (k == dsaIdx) rows.add(_dsaRow(context));
        }
        if (dsaIdx < 0) rows.add(_dsaRow(context));
        final done = items.where((i) {
          final v = app.logValue(i.id, logKeyFor(i, day));
          return v != null && !v.isEmpty;
        }).length + (app.dsaDone(dkey(day)) ? 1 : 0);

        return ListView(
          padding: const EdgeInsets.only(bottom: 110),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    const Icon(Icons.bedtime_outlined, color: Color(0xFF7986CB)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              sleep != null
                                  ? '${fmtDur(sleep)} of sleep'
                                  : (bed == null && wake == null ? 'Sleep not filled in yet' : 'Fill both times to see your sleep'),
                              style: TextStyle(color: p.text, fontSize: 15.5, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(
                              '${bed == null ? '—' : fmtClock(bed)} → ${wake == null ? '—' : fmtClock(wake)}'
                              '${tonight == null ? '' : '   ·   tonight: ${fmtClock(tonight)}'}',
                              style: TextStyle(color: p.muted, fontSize: 13)),
                        ],
                      ),
                    ),
                    Text('$done/${items.length + 1}', style: TextStyle(color: p.muted, fontSize: 13)),
                  ],
                ),
              ),
            ),
            SectionTitle(sameDay(day, clockNow()) ? 'Today\'s list' : 'List for ${fmtDate(day)}',
                trailing: TextButton.icon(
                  icon: const Icon(Icons.tune, size: 16),
                  label: const Text('Edit list'),
                  onPressed: () =>
                      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const LogItemsPage())),
                )),
            ...rows,
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: listening ? kMissed : p.accent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: Icon(Voice.keyboardMode ? Icons.keyboard_voice : Icons.mic),
                  label: Text(listening ? 'Listening…' : 'Speak your list'),
                  onPressed: _speak,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Text(
                  'For example: "6:15 pe utha, 6:40 pe naha liya, 7 baje sadhana ki 50 minute, '
                  'DSA ke 2 question kiye arrays pe, raat 12:30 baje soya tha".',
                  style: TextStyle(color: p.muted, fontSize: 12.5, height: 1.4)),
            ),
          ],
        );
      },
    );
  }

  Widget _row(BuildContext context, LogItem i) {
    final p = Pal.of(context);
    final day = widget.day;
    final key = logKeyFor(i, day);
    final v = app.logValue(i.id, key);
    final state = app.logState(i, key);
    final target = app.targetFor(i, parseKey(key));
    final sub = <String>[
      if (i.previousNight) 'last night',
      if (target != null && i.hasTime) 'routine ${fmtClock(target)}',
      if (i.targetMinutes != null && i.type == LogType.timeDur) fmtDur(i.targetMinutes!),
      if (state != LogState.none && state != LogState.done && v != null) logStateLabel(state),
    ];
    final col = logStateColor(context, state);
    return InkWell(
      onTap: i.type == LogType.rating ? null : () => editLogValue(context, i, day),
      onLongPress: v == null ? null : () => app.setLog(i.id, key, null),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: i.colour.withValues(alpha: 0.18), shape: BoxShape.circle),
              child: Icon(i.iconData, size: 19, color: i.colour),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(i.name, style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w500)),
                  if (sub.isNotEmpty)
                    Text(sub.join(' · '), style: TextStyle(color: p.muted, fontSize: 12)),
                ],
              ),
            ),
            if (i.type == LogType.rating)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var n = 1; n <= 5; n++)
                    GestureDetector(
                      onTap: () => app.setLog(i.id, key, v?.n == n ? null : LogValue(n: n)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Icon(
                          (v?.n ?? 0) >= n ? Icons.circle : Icons.circle_outlined,
                          size: 20,
                          color: (v?.n ?? 0) >= n ? i.colour : p.line,
                        ),
                      ),
                    ),
                ],
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: v == null ? Colors.transparent : col.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: v == null ? p.line : col.withValues(alpha: 0.6)),
                ),
                child: Text(logSummary(i, v),
                    style: TextStyle(color: v == null ? p.muted : p.text, fontSize: 13, fontWeight: FontWeight.w600)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dsaRow(BuildContext context) {
    final p = Pal.of(context);
    final key = dkey(widget.day);
    final d = app.dsaOn(key);
    final w = roadmapWeekFor(widget.day);
    final bits = <String>[
      if (d != null && d.problems > 0) '${d.problems} problem${d.problems == 1 ? '' : 's'}',
      if (d != null && d.minutes > 0) fmtDur(d.minutes),
    ];
    final done = d?.any ?? false;
    final col = done ? kDone : (key.compareTo(dkey(clockNow())) < 0 ? kMissed : p.muted);
    return InkWell(
      onTap: () => editDsa(context, widget.day),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: RKind.dsa.color.withValues(alpha: 0.18), shape: BoxShape.circle),
              child: Icon(Icons.code, size: 19, color: RKind.dsa.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DSA practice', style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w500)),
                  Text(
                      d != null && d.topic.isNotEmpty
                          ? d.topic
                          : (w == null ? 'your own practice' : 'roadmap week ${w.week}'),
                      style: TextStyle(color: p.muted, fontSize: 12)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: done ? col.withValues(alpha: 0.16) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: done ? col.withValues(alpha: 0.6) : p.line),
              ),
              child: Text(done ? (bits.isEmpty ? 'Done' : bits.join(' · ')) : '—',
                  style: TextStyle(color: done ? p.text : p.muted, fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- editing the list itself ----------------

class LogItemsPage extends StatelessWidget {
  const LogItemsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Daily list')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editItem(context, null),
          icon: const Icon(Icons.add),
          label: const Text('Row'),
        ),
        body: ReorderableListView(
          padding: const EdgeInsets.only(bottom: 90),
          header: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
                'Drag to reorder. Hidden rows keep their history. DSA always has its own row.',
                style: TextStyle(color: p.muted, fontSize: 13)),
          ),
          onReorder: (a, b) => app.moveLogItem(a, b > a ? b - 1 : b),
          children: [
            for (final i in app.logItems)
              ListTile(
                key: ValueKey(i.id),
                leading: Icon(i.iconData, color: i.hidden ? p.muted : i.colour),
                title: Text(i.name, style: TextStyle(color: i.hidden ? p.muted : p.text)),
                subtitle: Text(_typeLabel(i.type) + (i.hidden ? ' · hidden' : ''),
                    style: TextStyle(color: p.muted, fontSize: 12.5)),
                trailing: const Icon(Icons.drag_handle),
                onTap: () => _editItem(context, i),
              ),
          ],
        ),
      ),
    );
  }
}

String _typeLabel(LogType t) {
  switch (t) {
    case LogType.time:
      return 'Time';
    case LogType.timeDur:
      return 'Time and how long';
    case LogType.yesno:
      return 'Done or not';
    case LogType.rating:
      return 'Rating 1 to 5';
    case LogType.count:
      return 'Count';
  }
}

const _itemColors = [
  0xFFF6BF26, 0xFF7986CB, 0xFF26A69A, 0xFFF49A2C, 0xFF66BB6A, 0xFFAB47BC, 0xFFEC407A, 0xFF5B8DEF,
];

Future<void> _editItem(BuildContext context, LogItem? existing) {
  final i = existing == null
      ? LogItem(id: newId(), name: '', type: LogType.time, winStart: 3 * 60, winEnd: 27 * 60)
      : LogItem.fromJson(existing.toJson());
  final name = TextEditingController(text: i.name);
  final words = TextEditingController(text: i.words.join(', '));
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        final p = Pal.of(ctx);
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(existing == null ? 'New row' : 'Edit row',
                    style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                TextField(
                  controller: name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Name', hintText: 'Meditation, Gym, Water…'),
                ),
                const SizedBox(height: 12),
                Text('What you fill in', style: TextStyle(color: p.muted, fontSize: 12.5)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final t in LogType.values)
                      ChoiceChip(
                        label: Text(_typeLabel(t)),
                        selected: i.type == t,
                        onSelected: (_) => setS(() => i.type = t),
                      ),
                  ],
                ),
                if (i.hasTime) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final m = await pickMinutes(ctx, (i.targetTime ?? 7 * 60) % 1440);
                            if (m != null) setS(() => i.targetTime = m);
                          },
                          child: Text(i.targetTime == null ? 'Target time: none' : 'Target ${fmtClock(i.targetTime!)}'),
                        ),
                      ),
                      if (i.targetTime != null)
                        IconButton(onPressed: () => setS(() => i.targetTime = null), icon: const Icon(Icons.close)),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: words,
                  decoration: const InputDecoration(
                      labelText: 'Words you might say (comma separated)', hintText: 'meditation, dhyan, ध्यान'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final e in logIcons.entries)
                      ChoiceChip(
                        label: Icon(e.value, size: 18),
                        selected: i.icon == e.key,
                        onSelected: (_) => setS(() => i.icon = e.key),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final c in _itemColors)
                      GestureDetector(
                        onTap: () => setS(() => i.color = c),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Color(c),
                            shape: BoxShape.circle,
                            border: Border.all(color: i.color == c ? p.text : Colors.transparent, width: 2.5),
                          ),
                        ),
                      ),
                  ],
                ),
                if (existing != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: i.hidden,
                    onChanged: (v) => setS(() => i.hidden = v),
                    title: const Text('Hide this row'),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (existing != null && !['woke', 'slept', 'sadhanaAm', 'sadhanaPm'].contains(existing.id))
                      TextButton(
                        onPressed: () {
                          app.logItems.removeWhere((x) => x.id == existing.id);
                          app.touch();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Delete', style: TextStyle(color: kMissed)),
                      ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () {
                        final n = name.text.trim();
                        if (n.isEmpty) return;
                        i.name = n;
                        i.words = words.text
                            .split(',')
                            .map((e) => e.trim().toLowerCase())
                            .where((e) => e.isNotEmpty)
                            .toList();
                        app.saveLogItem(i);
                        Navigator.pop(ctx);
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
