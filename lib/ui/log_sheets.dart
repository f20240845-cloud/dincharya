import 'package:flutter/material.dart';

import '../models.dart';
import '../seed_data.dart';
import '../store.dart';
import 'common.dart';

Widget grabber(BuildContext context) => Center(
      child: Container(
        width: 36,
        height: 4,
        margin: const EdgeInsets.only(top: 10, bottom: 6),
        decoration: BoxDecoration(color: Pal.of(context).line, borderRadius: BorderRadius.circular(2)),
      ),
    );

/// "6:15 AM", "6:40 AM · 50 min", "Done", "Mood 4/5", or "—".
String logSummary(LogItem i, LogValue? v) {
  if (v == null || v.isEmpty) return '—';
  switch (i.type) {
    case LogType.time:
      return v.t == null ? 'Done' : fmtClock(v.t!);
    case LogType.timeDur:
      final bits = <String>[if (v.t != null) fmtClock(v.t!), if (v.m != null) fmtDur(v.m!)];
      return bits.isEmpty ? 'Done' : bits.join(' · ');
    case LogType.yesno:
      if (v.yes == false) return 'Not done';
      return v.m == null ? 'Done' : 'Done · ${fmtDur(v.m!)}';
    case LogType.rating:
      return v.n == null ? '—' : '${v.n}/5';
    case LogType.count:
      return '${v.n ?? 0}';
  }
}

Color logStateColor(BuildContext context, LogState s) {
  switch (s) {
    case LogState.onTime:
      return kDone;
    case LogState.done:
      return kDone;
    case LogState.late:
      return kPartial;
    case LogState.missed:
      return kMissed;
    case LogState.none:
      return Pal.of(context).muted;
  }
}

String logStateLabel(LogState s) {
  switch (s) {
    case LogState.onTime:
      return 'on time';
    case LogState.done:
      return 'done';
    case LogState.late:
      return 'late';
    case LogState.missed:
      return 'missed';
    case LogState.none:
      return '';
  }
}

/// The day a daily-list row reads and writes: bedtime rows use the evening before.
String logKeyFor(LogItem i, DateTime day) => i.previousNight ? dkey(addDays(day, -1)) : dkey(day);

/// Edits one row of the daily list for [day].
Future<void> editLogValue(BuildContext context, LogItem item, DateTime day) async {
  final key = logKeyFor(item, day);
  final cur = app.logValue(item.id, key);
  final p = Pal.of(context);
  final nowMin = clockNow().hour * 60 + clockNow().minute;

  int fold(int m) => (item.previousNight && m < item.winStart) ? m + 1440 : m;

  if (item.type == LogType.yesno) {
    final v = cur?.yes;
    app.setLog(item.id, key, v == null ? LogValue(yes: true) : (v ? LogValue(yes: false) : null));
    return;
  }
  if (item.type == LogType.time) {
    final initial = cur?.t ?? app.targetFor(item, parseKey(key)) ?? nowMin;
    final choice = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            grabber(ctx),
            Text(item.previousNight ? '${item.name} (the night before)' : item.name,
                style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(cur?.t == null ? 'Not filled yet' : 'Now: ${fmtClock(cur!.t!)}',
                style: TextStyle(color: p.muted, fontSize: 13)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.bolt, size: 18),
                    label: const Text('Just now'),
                    onPressed: () => Navigator.pop(ctx, 'now'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.schedule, size: 18),
                    label: const Text('Pick time'),
                    onPressed: () => Navigator.pop(ctx, 'pick'),
                  ),
                ),
              ],
            ),
            if (cur != null)
              TextButton.icon(
                icon: const Icon(Icons.delete_outline, color: kMissed, size: 18),
                label: const Text('Clear', style: TextStyle(color: kMissed)),
                onPressed: () => Navigator.pop(ctx, 'clear'),
              ),
          ],
        ),
      ),
    );
    if (choice == 'now') {
      app.setLog(item.id, key, LogValue(t: fold(nowMin)));
    } else if (choice == 'pick' && context.mounted) {
      final m = await pickMinutes(context, initial % 1440);
      if (m != null) app.setLog(item.id, key, LogValue(t: fold(m)));
    } else if (choice == 'clear') {
      app.setLog(item.id, key, null);
    }
    return;
  }
  if (item.type == LogType.timeDur) {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => _TimeDurSheet(item: item, keyDate: key),
    );
    return;
  }
  if (item.type == LogType.rating) {
    // Rating rows are filled inline; this path cycles for safety.
    final n = ((cur?.n ?? 0) % 5) + 1;
    app.setLog(item.id, key, LogValue(n: n));
    return;
  }
  if (item.type == LogType.count) {
    app.setLog(item.id, key, LogValue(n: (cur?.n ?? 0) + 1));
  }
}

class _TimeDurSheet extends StatefulWidget {
  final LogItem item;
  final String keyDate;
  const _TimeDurSheet({required this.item, required this.keyDate});

  @override
  State<_TimeDurSheet> createState() => _TimeDurSheetState();
}

class _TimeDurSheetState extends State<_TimeDurSheet> {
  int? t;
  int? m;

  @override
  void initState() {
    super.initState();
    final cur = app.logValue(widget.item.id, widget.keyDate);
    t = cur?.t;
    m = cur?.m ?? widget.item.targetMinutes;
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final item = widget.item;
    final target = app.targetFor(item, parseKey(widget.keyDate));
    final nowMin = clockNow().hour * 60 + clockNow().minute;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          grabber(context),
          Text(item.name, style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w600)),
          if (target != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Routine: ${fmtClock(target)}${item.targetMinutes == null ? '' : ', ${fmtDur(item.targetMinutes!)}'}',
                  style: TextStyle(color: p.muted, fontSize: 13)),
            ),
          const SizedBox(height: 14),
          Text('Started at', style: TextStyle(color: p.muted, fontSize: 12.5)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(t == null ? 'Pick time' : fmtClock(t!)),
                selected: t != null,
                onSelected: (_) async {
                  final x = await pickMinutes(context, (t ?? target ?? nowMin) % 1440);
                  if (x != null) setState(() => t = x < item.winStart && x + 1440 <= item.winEnd ? x + 1440 : x);
                },
              ),
              ActionChip(
                label: Text('Ended just now${m == null ? '' : ' (started ${fmtClock(nowMin - m!)})'}'),
                onPressed: () => setState(() => t = nowMin - (m ?? 0)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('How long', style: TextStyle(color: p.muted, fontSize: 12.5)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final d in const [10, 20, 30, 40, 45, 50, 60, 75, 90])
                ChoiceChip(label: Text(fmtDur(d)), selected: m == d, onSelected: (_) => setState(() => m = d)),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              TextButton(
                onPressed: () {
                  app.setLog(item.id, widget.keyDate, null);
                  Navigator.pop(context);
                },
                child: const Text('Clear', style: TextStyle(color: kMissed)),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () {
                  app.setLog(item.id, widget.keyDate, LogValue(t: t ?? (nowMin - (m ?? 0)), m: m));
                  Navigator.pop(context);
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------- DSA ----------------

Future<void> editDsa(BuildContext context, DateTime day) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (ctx) => _DsaSheet(day: day),
  );
}

class _DsaSheet extends StatefulWidget {
  final DateTime day;
  const _DsaSheet({required this.day});

  @override
  State<_DsaSheet> createState() => _DsaSheetState();
}

class _DsaSheetState extends State<_DsaSheet> {
  late DsaDay d;
  bool no = false;
  late TextEditingController topic;
  late TextEditingController note;

  @override
  void initState() {
    super.initState();
    final key = dkey(widget.day);
    final cur = app.dsaOn(key);
    d = cur == null ? DsaDay(date: key) : DsaDay.fromJson(cur.toJson());
    topic = TextEditingController(text: d.topic);
    note = TextEditingController(text: d.note);
  }

  @override
  void dispose() {
    topic.dispose();
    note.dispose();
    super.dispose();
  }

  List<String> _suggestions() {
    final w = roadmapWeekFor(widget.day);
    if (w == null) return const [];
    final out = <String>[];
    for (final line in w.solve.split('\n')) {
      for (final part in line.split(RegExp(r',\s*(?![^()]*\))'))) {
        var t = part.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
        if (t.contains(':')) t = t.split(':').last.trim();
        if (t.isNotEmpty && t != 'Nothing new' && !out.contains(t)) out.add(t);
      }
    }
    return out.take(8).toList();
  }

  void _save() {
    d.topic = topic.text.trim();
    d.note = note.text.trim();
    if (d.problems > 0 || d.minutes > 0) d.done = true;
    app.saveDsa(d);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final sugg = _suggestions();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            grabber(context),
            Row(
              children: [
                Expanded(
                  child: Text('DSA · ${relDate(widget.day, clockNow())}',
                      style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w600)),
                ),
                FilledButton(onPressed: _save, child: const Text('Save')),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _bigToggle(context, true, 'Done', Icons.check),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _bigToggle(context, false, 'Not today', Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Problems solved on your own', style: TextStyle(color: p.muted, fontSize: 12.5)),
            const SizedBox(height: 6),
            Row(
              children: [
                IconButton.outlined(
                  onPressed: d.problems <= 0 ? null : () => setState(() => d.problems--),
                  icon: const Icon(Icons.remove),
                ),
                SizedBox(
                  width: 64,
                  child: Text('${d.problems}',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.text, fontSize: 26, fontWeight: FontWeight.w700)),
                ),
                IconButton.outlined(
                  onPressed: () => setState(() {
                    d.problems++;
                    d.done = true;
                  }),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Time spent', style: TextStyle(color: p.muted, fontSize: 12.5)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final m in const [20, 30, 50, 60, 90, 100, 120])
                  ChoiceChip(
                    label: Text(fmtDur(m)),
                    selected: d.minutes == m,
                    onSelected: (v) => setState(() {
                      d.minutes = v ? m : 0;
                      if (v) d.done = true;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: topic,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Topic', hintText: 'Recursion, Sliding window…'),
            ),
            if (sugg.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in sugg)
                    ActionChip(label: Text(s), onPressed: () => setState(() => topic.text = s)),
                ],
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: note,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Note', hintText: 'What to redo, where you got stuck'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bigToggle(BuildContext context, bool value, String label, IconData icon) {
    final p = Pal.of(context);
    final on = value ? d.any : no;
    final col = value ? kDone : kMissed;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() {
        if (value) {
          d.done = true;
          no = false;
        } else {
          d.done = false;
          d.problems = 0;
          d.minutes = 0;
          no = true;
        }
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: on ? col.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? col : p.line, width: 1.5),
        ),
        child: Column(
          children: [
            Icon(icon, color: on ? col : p.muted),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: on ? p.text : p.muted, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
