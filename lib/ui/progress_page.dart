import 'package:flutter/material.dart';

import '../models.dart';
import '../seed_data.dart';
import '../store.dart';
import 'common.dart';
import 'heatmap.dart';
import 'log_sheets.dart';
import 'task_sheets.dart';

/// Progress: daily DSA (with its own GitHub-style calendar), tasks, and the daily-list habits.
class ProgressPage extends StatefulWidget {
  final ValueChanged<DateTime>? onOpenDay;
  const ProgressPage({super.key, this.onOpenDay});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  int seg = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Text('Progress'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 0, label: Text('DSA'), icon: Icon(Icons.code, size: 18)),
                  ButtonSegment(value: 1, label: Text('Tasks'), icon: Icon(Icons.checklist, size: 18)),
                  ButtonSegment(value: 2, label: Text('Habits'), icon: Icon(Icons.self_improvement, size: 18)),
                ],
                selected: {seg},
                onSelectionChanged: (s) => setState(() => seg = s.first),
              ),
            ),
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          switch (seg) {
            case 0:
              return const DsaView();
            case 1:
              return _TasksView(onOpenDay: widget.onOpenDay);
            default:
              return const _HabitsView();
          }
        },
      ),
    );
  }
}

// ---------------- DSA ----------------

int dsaLevel(DateTime d) {
  final x = app.dsaOn(dkey(d));
  if (x == null || !x.any) return -1;
  if (x.problems <= 0) return 1;
  if (x.problems <= 2) return 2;
  if (x.problems <= 4) return 3;
  return 4;
}

class DsaView extends StatefulWidget {
  const DsaView({super.key});

  @override
  State<DsaView> createState() => _DsaViewState();
}

class _DsaViewState extends State<DsaView> {
  DateTime selected = dateOnly(clockNow());
  late int week = (roadmapWeekFor(clockNow())?.week ?? 1);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final today = dateOnly(clockNow());
    final todayKey = dkey(today);
    final streak = app.dsaStreak(today);
    final best = app.dsaBestStreak();
    final rw = dsaRoadmap[(week - 1).clamp(0, dsaRoadmap.length - 1).toInt()];
    final wStart = rw.starts;
    final wEnd = dkey(addDays(parseKey(rw.starts), 6));
    final solvedWeek = app.dsaProblems(wStart, wEnd);
    final total = app.dsaProblems('', '');
    final planned = dsaRoadmap.fold<int>(0, (a, w) => a + w.planned);
    final doneToday = app.dsaDone(todayKey);
    final nowMin = clockNow().hour * 60 + clockNow().minute;
    final sel = app.dsaOn(dkey(selected));
    final recent = app.dsa.values.where((x) => x.any).toList()..sort((a, b) => b.date.compareTo(a.date));

    return ListView(
      padding: const EdgeInsets.only(bottom: 110),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              StatCard('$streak', 'day streak', color: streak > 0 ? kDone : null),
              const SizedBox(width: 10),
              StatCard('$best', 'best streak'),
              const SizedBox(width: 10),
              StatCard('$total/$planned', 'problems to SI'),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => editDsa(context, today),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: (doneToday ? kDone : RKind.dsa.color).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: (doneToday ? kDone : RKind.dsa.color).withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Icon(doneToday ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: doneToday ? kDone : RKind.dsa.color, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(doneToday ? 'DSA done today' : 'DSA not done yet today',
                            style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(
                            doneToday
                                ? _dsaLine(app.dsaOn(todayKey)!)
                                : (nowMin >= 18 * 60
                                    ? 'Bad-day rule: one problem, 20 minutes, before dinner.'
                                    : 'Tap to log it. Your routine puts it at nine.'),
                            style: TextStyle(color: p.muted, fontSize: 13)),
                      ],
                    ),
                  ),
                  Icon(Icons.edit_outlined, color: p.muted, size: 20),
                ],
              ),
            ),
          ),
        ),
        SectionTitle('Calendar to SI season',
            trailing: Text('28 Dec – 25 Jul', style: TextStyle(color: p.muted, fontSize: 12))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Heatmap(
            firstWeek: parseKey(dsaRoadmap.first.starts),
            weeks: dsaRoadmap.length,
            level: dsaLevel,
            selected: selected,
            showFuture: true,
            onTap: (d) => setState(() {
              selected = d;
              week = roadmapWeekFor(d)?.week ?? week;
            }),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: HeatLegend(less: 'Done, 0 problems', more: '5+ problems'),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                    '${relDate(selected, today)} · ${sel == null || !sel.any ? (selected.isAfter(today) ? 'still to come' : 'not done') : _dsaLine(sel)}',
                    style: TextStyle(color: p.text, fontSize: 14)),
              ),
              if (!selected.isAfter(today))
                TextButton(onPressed: () => editDsa(context, selected), child: const Text('Edit')),
            ],
          ),
        ),
        SectionTitle('Roadmap',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: week <= 1 ? null : () => setState(() => week--),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('Week $week', style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: week >= dsaRoadmap.length ? null : () => setState(() => week++),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(14)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Pill(rw.phase, color: _phaseColor(rw.phase)),
                    const SizedBox(width: 8),
                    Text('from ${fmtDate(parseKey(rw.starts))}', style: TextStyle(color: p.muted, fontSize: 12.5)),
                    const Spacer(),
                    if (rw.hours > 0) Text('~${rw.hours} h', style: TextStyle(color: p.muted, fontSize: 12.5)),
                  ],
                ),
                const SizedBox(height: 12),
                _rmLine(p, 'Solve on DSA Core', rw.solve),
                if (rw.watch != 'None') _rmLine(p, 'Watch in the course first', rw.watch),
                if (rw.planned > 0) ...[
                  const SizedBox(height: 4),
                  Text('$solvedWeek of ${rw.planned} problems logged this week',
                      style: TextStyle(color: p.text, fontSize: 13.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (solvedWeek / rw.planned).clamp(0.0, 1.0).toDouble(),
                      minHeight: 6,
                      backgroundColor: p.card2,
                      color: kDone,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (rw.contest != 'None yet' && rw.contest != 'Skip') _rmLine(p, 'LeetCode contest', rw.contest),
                if (rw.also.isNotEmpty) _rmLine(p, 'Also this week', rw.also),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Text('From your "DSA roadmap to SI season" sheet.',
              style: TextStyle(color: p.muted, fontSize: 12)),
        ),
        const SectionTitle('Recent'),
        for (final d in recent.take(10))
          ListTile(
            dense: true,
            leading: Icon(Icons.check_circle, color: kDone.withValues(alpha: 0.9)),
            title: Text(fmtDate(parseKey(d.date)), style: TextStyle(color: p.text)),
            subtitle: Text(_dsaLine(d), style: TextStyle(color: p.muted)),
            onTap: () => editDsa(context, parseKey(d.date)),
          ),
        if (recent.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Nothing logged yet. Tap the card above, or say "aaj DSA ke 2 question kiye" to the mic.',
                style: TextStyle(color: p.muted, fontSize: 13.5)),
          ),
      ],
    );
  }

  Widget _rmLine(Pal p, String label, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(),
              style: TextStyle(color: p.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
          const SizedBox(height: 3),
          Text(text, style: TextStyle(color: p.text, fontSize: 14, height: 1.35)),
        ],
      ),
    );
  }
}

Color _phaseColor(String phase) {
  switch (phase) {
    case 'Foundations':
      return const Color(0xFF5B8DEF);
    case 'Exams':
      return const Color(0xFF8D99AE);
    case 'Core patterns':
      return const Color(0xFF26A69A);
    case 'Trees, graphs, DP':
      return const Color(0xFFAB47BC);
    default:
      return const Color(0xFFF2A93B);
  }
}

String _dsaLine(DsaDay d) {
  final bits = <String>[
    if (d.problems > 0) '${d.problems} problem${d.problems == 1 ? '' : 's'}',
    if (d.minutes > 0) fmtDur(d.minutes),
    if (d.topic.isNotEmpty) d.topic,
  ];
  return bits.isEmpty ? 'done' : bits.join(' · ');
}

// ---------------- tasks ----------------

int _taskLevel(DateTime d) {
  final s = app.dayScore(dkey(d));
  if (s == null) return -1;
  if (s <= 0) return 0;
  if (s < 0.3) return 1;
  if (s < 0.55) return 2;
  if (s < 0.8) return 3;
  return 4;
}

class _TasksView extends StatefulWidget {
  final ValueChanged<DateTime>? onOpenDay;
  const _TasksView({this.onOpenDay});

  @override
  State<_TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<_TasksView> {
  DateTime selected = dateOnly(clockNow());

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final today = dateOnly(clockNow());
    var streak = 0;
    var d = today;
    if ((app.dayScore(dkey(d)) ?? 0) < 0.5) d = addDays(d, -1);
    while ((app.dayScore(dkey(d)) ?? 0) >= 0.5) {
      streak++;
      d = addDays(d, -1);
    }
    var wkSum = 0.0;
    var wkDays = 0;
    var wkDone = 0;
    var wkTotal = 0;
    for (var i = 0; i < 7; i++) {
      final k = dkey(addDays(weekStart(today), i));
      final s = app.dayScore(k);
      if (s != null) {
        wkSum += s;
        wkDays++;
      }
      for (final t in app.tasksOn(k)) {
        wkTotal++;
        if (t.status == TaskStatus.done) wkDone++;
      }
    }
    final selTasks = app.tasksOn(dkey(selected));
    final selScore = app.dayScore(dkey(selected));
    return ListView(
      padding: const EdgeInsets.only(bottom: 110),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              StatCard('$streak', 'day streak'),
              const SizedBox(width: 10),
              StatCard(wkDays == 0 ? '–' : '${(wkSum / wkDays * 100).round()}%', 'this week'),
              const SizedBox(width: 10),
              StatCard('$wkDone/$wkTotal', 'tasks ticked'),
            ],
          ),
        ),
        const SectionTitle('Last 6 months'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Heatmap(
            firstWeek: addDays(weekStart(today), -25 * 7),
            weeks: 26,
            level: _taskLevel,
            selected: selected,
            onTap: (x) => setState(() => selected = x),
          ),
        ),
        const Padding(padding: EdgeInsets.fromLTRB(16, 10, 16, 0), child: HeatLegend()),
        SectionTitle(
          '${relDate(selected, today)} · ${selected.day} ${monShort[selected.month - 1]}',
          trailing: widget.onOpenDay == null
              ? null
              : TextButton(onPressed: () => widget.onOpenDay!(selected), child: const Text('Open in calendar')),
        ),
        if (selTasks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('No tasks on this day.', style: TextStyle(color: p.muted, fontSize: 14)),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('${((selScore ?? 0) * 100).round()}% complete', style: TextStyle(color: p.muted, fontSize: 13)),
          ),
          for (final t in selTasks)
            ListTile(
              dense: true,
              onTap: () => showTaskSheet(context, t),
              leading: Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: t.status == TaskStatus.none ? Colors.transparent : statusColor(t.status).withValues(alpha: 0.9),
                  border: Border.all(color: t.status == TaskStatus.none ? p.line : statusColor(t.status)),
                ),
                child: Text(
                    t.status == TaskStatus.done
                        ? '✓'
                        : t.status == TaskStatus.partial
                            ? '~'
                            : t.status == TaskStatus.missed
                                ? '✕'
                                : '',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F1115))),
              ),
              title: Text(t.title, style: TextStyle(color: p.text, fontSize: 14.5)),
              subtitle: Text(taskSubtitle(t), style: TextStyle(color: p.muted, fontSize: 12)),
            ),
        ],
      ],
    );
  }
}

// ---------------- habits from the daily list ----------------

class _HabitsView extends StatelessWidget {
  const _HabitsView();

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final today = dateOnly(clockNow());
    final monday = weekStart(today);
    final items = app.visibleLogItems;
    var sleepSum = 0;
    var sleepN = 0;
    for (var i = 0; i < 7; i++) {
      final m = app.sleepMinutes(addDays(today, -i));
      if (m != null) {
        sleepSum += m;
        sleepN++;
      }
    }
    var journalDays = 0;
    for (var i = 0; i < 7; i++) {
      if (app.journaledOn(dkey(addDays(today, -i)))) journalDays++;
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 110),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              StatCard(sleepN == 0 ? '–' : fmtDur((sleepSum / sleepN).round()), 'avg sleep, 7 nights'),
              const SizedBox(width: 10),
              StatCard('$journalDays/7', 'days journaled'),
            ],
          ),
        ),
        for (final i in items) _habitCard(context, p, i, today, monday),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Text('Bright green = on time with your routine, darker = done late. Empty = not filled.',
              style: TextStyle(color: p.muted, fontSize: 12.5)),
        ),
      ],
    );
  }

  Widget _habitCard(BuildContext context, Pal p, LogItem i, DateTime today, DateTime monday) {
    var filled = 0;
    var onTime = 0;
    for (var k = 0; k < 7; k++) {
      final d = addDays(monday, k);
      if (d.isAfter(today)) break;
      final key = dkey(d);
      final v = app.logValue(i.id, key);
      if (v != null && !v.isEmpty) filled++;
      if (app.logState(i, key) == LogState.onTime) onTime++;
    }
    final daysSoFar = today.difference(monday).inDays + 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(i.iconData, color: i.colour, size: 20),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(i.name, style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w600))),
                Text(i.hasTime ? '$onTime/$daysSoFar on time this week' : '$filled/$daysSoFar this week',
                    style: TextStyle(color: p.muted, fontSize: 12.5)),
              ],
            ),
            const SizedBox(height: 8),
            Heatmap(
              firstWeek: addDays(monday, -11 * 7),
              weeks: 12,
              cell: 14,
              level: (d) => app.logLevel(i, dkey(d)),
            ),
          ],
        ),
      ),
    );
  }
}
