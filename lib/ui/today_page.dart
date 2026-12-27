import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import 'common.dart';
import 'log_sheets.dart';
import 'more_page.dart' show ManifestPage, RoutinePage;
import 'task_sheets.dart';

/// The daily checklist: routine now/next, the daily check-in, classes, and tasks with ✓ / ~ / ✕.
class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  DateTime day = dateOnly(clockNow());
  bool showRoutine = false;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final now = clockNow();
        final key = dkey(day);
        final isToday = sameDay(day, now);
        final tasks = app.tasksOn(key);
        final classes = app.classesOn(day);
        final brk = app.breakOn(day);
        final pending = app.pendingReview(now);
        final score = app.dayScore(key);
        final doneCount = tasks.where((t) => t.status == TaskStatus.done).length;
        final routine = app.routineOn(day);
        final plan = app.reflectionOn(dkey(addDays(day, -1)));
        final focus = app.settings.focusPattern;
        Manifestation? man;
        if (app.manifests.isNotEmpty) {
          final pinned = app.manifests.where((m) => m.pinned).toList();
          final pool = pinned.isNotEmpty ? pinned : app.manifests;
          man = pool[(day.day + day.month * 31) % pool.length];
        }

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 16,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(relDate(day, now)),
                Text('${wdLong[day.weekday - 1]}, ${day.day} ${monLong[day.month - 1]}',
                    style: TextStyle(color: p.muted, fontSize: 12.5, fontWeight: FontWeight.w400)),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Previous day',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(() => day = addDays(day, -1)),
              ),
              IconButton(
                tooltip: 'Today',
                icon: const Icon(Icons.today),
                onPressed: () => setState(() => day = dateOnly(clockNow())),
              ),
              IconButton(
                tooltip: 'Next day',
                icon: const Icon(Icons.chevron_right),
                onPressed: () => setState(() => day = addDays(day, 1)),
              ),
              IconButton(
                tooltip: 'New task',
                icon: const Icon(Icons.add),
                onPressed: () => showTaskEditor(context, date: day),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 110),
            children: [
              if (man != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () =>
                        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ManifestPage())),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(colors: [
                          const Color(0xFFAB47BC).withValues(alpha: 0.28),
                          const Color(0xFF5B8DEF).withValues(alpha: 0.22),
                        ]),
                      ),
                      child: Row(
                        children: [
                          const Text('✨', style: TextStyle(fontSize: 18)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(man.text,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: p.text, fontSize: 14.5, height: 1.3)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (pending.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => showReviewSheet(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: kPartial.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: kPartial.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.rate_review_outlined, color: kPartial, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                                '${pending.length} unfinished task${pending.length == 1 ? '' : 's'} to review',
                                style: TextStyle(color: p.text, fontSize: 14.5)),
                          ),
                          Text('Review', style: TextStyle(color: p.accent, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
              if (plan.hasPlan || focus.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.accent.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (focus.isNotEmpty)
                          Text('This week: stop "$focus"',
                              style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w600)),
                        if (focus.isNotEmpty && plan.hasPlan) const SizedBox(height: 6),
                        if (plan.hasPlan)
                          Text('Plan: if ${plan.ifWhen}, I will ${plan.thenDo}.',
                              style: TextStyle(color: p.text, fontSize: 14, height: 1.35)),
                      ],
                    ),
                  ),
                ),
              if (routine.isNotEmpty && isToday) _nowNext(context, routine, now),
              const SectionTitle('Check-in'),
              _checkIn(context),
              if (tasks.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$doneCount of ${tasks.length} done · ${((score ?? 0) * 100).round()}%',
                          style: TextStyle(color: p.muted, fontSize: 13)),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: score ?? 0,
                          minHeight: 6,
                          backgroundColor: p.card2,
                          color: kDone,
                        ),
                      ),
                    ],
                  ),
                ),
              if (brk != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Text('No classes: ${brk.label.isEmpty ? 'break' : brk.label}',
                      style: TextStyle(color: p.muted, fontSize: 13.5)),
                ),
              if (classes.isNotEmpty) ...[
                const SectionTitle('Classes'),
                for (final s in classes) _classRow(context, s),
              ],
              SectionTitle('Tasks',
                  trailing: Text('✓ 70–100   ~ 20–70   ✕ 0–20', style: TextStyle(color: p.muted, fontSize: 11))),
              if (tasks.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                      'Nothing planned. Tap the mic and say something like\n'
                      '"DD quiz next Friday at 5 pm" or "kal subah 7 baje gym".',
                      style: TextStyle(color: p.muted, fontSize: 14, height: 1.4)),
                ),
              for (final t in tasks) _taskTile(context, t),
              if (routine.isNotEmpty) ...[
                SectionTitle('Routine',
                    trailing: TextButton(
                      onPressed: () => setState(() => showRoutine = !showRoutine),
                      child: Text(showRoutine ? 'Hide' : 'Show all'),
                    )),
                if (showRoutine)
                  for (final b in routine.where((b) => b.kind != RKind.sleep)) _routineRow(context, b, now),
                if (showRoutine)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: TextButton.icon(
                      icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                      label: const Text('Edit routine'),
                      onPressed: () =>
                          Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const RoutinePage())),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _nowNext(BuildContext context, List<RoutineBlock> routine, DateTime now) {
    final p = Pal.of(context);
    final m = now.hour * 60 + now.minute;
    RoutineBlock? cur;
    for (final b in routine) {
      if (b.startMin <= m && m < b.endMin && b.kind != RKind.walk) cur ??= b;
    }
    // Classes count for "now" and "next" too.
    ClassSlot? curClass;
    int? nextStart;
    String nextTitle = '';
    Color nextColor = p.muted;
    for (final s in app.classesOn(now)) {
      if (s.startMin <= m && m < s.endMin) curClass = s;
      if (s.startMin > m && (nextStart == null || s.startMin < nextStart)) {
        final c = app.courseById(s.courseId)!;
        nextStart = s.startMin;
        nextTitle = '${c.short} ${s.kind}';
        nextColor = c.color;
      }
    }
    for (final b in routine) {
      if (b.startMin > m && b.kind != RKind.walk && b.kind != RKind.sleep) {
        if (nextStart == null || b.startMin < nextStart) {
          nextStart = b.startMin;
          nextTitle = b.title;
          nextColor = b.kind.color;
        }
        break;
      }
    }
    String nowTitle;
    String nowSub;
    Color nowColor;
    if (curClass != null) {
      final c = app.courseById(curClass.courseId)!;
      nowTitle = '${c.short} ${curClass.kind}';
      nowSub = '${fmtMin(curClass.startMin)} – ${fmtMin(curClass.endMin)}';
      nowColor = c.color;
    } else if (cur != null) {
      nowTitle = cur.title;
      nowSub = '${fmtMin(cur.startMin)} – ${fmtClock(cur.endMin)}${cur.note.isEmpty ? '' : '\n${cur.note}'}';
      nowColor = cur.kind.color;
    } else {
      nowTitle = 'Free';
      nowSub = '';
      nowColor = p.muted;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: AccentCard(
        accent: nowColor,
        background: p.card,
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        radius: 14,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('NOW', style: TextStyle(color: p.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
            const SizedBox(height: 2),
            Text(nowTitle, style: TextStyle(color: p.text, fontSize: 17, fontWeight: FontWeight.w600)),
            if (nowSub.isNotEmpty)
              Text(nowSub, style: TextStyle(color: p.muted, fontSize: 13, height: 1.35)),
            if (nextStart != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('NEXT  ', style: TextStyle(color: p.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: nextColor, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('${fmtMin(nextStart)} · $nextTitle',
                        overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text, fontSize: 14)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _checkIn(BuildContext context) {
    final p = Pal.of(context);
    final items = app.visibleLogItems;
    final chips = <Widget>[];
    void addChip(String label, String value, IconData icon, Color color, bool filled, VoidCallback onTap, Color state) {
      chips.add(Padding(
        padding: const EdgeInsets.only(right: 8),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            width: 104,
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            decoration: BoxDecoration(
              color: filled ? state.withValues(alpha: 0.14) : p.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: filled ? state.withValues(alpha: 0.55) : p.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(height: 6),
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.muted, fontSize: 11.5)),
                const SizedBox(height: 2),
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: filled ? p.text : p.muted, fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ));
    }

    for (final i in items) {
      final k = logKeyFor(i, day);
      final v = app.logValue(i.id, k);
      final st = app.logState(i, k);
      addChip(i.name, logSummary(i, v), i.iconData, i.colour, v != null && !v.isEmpty, () => editLogValue(context, i, day),
          logStateColor(context, st));
      if (i.id == 'sadhanaAm') {
        final d = app.dsaOn(dkey(day));
        final done = d?.any ?? false;
        addChip('DSA', done ? (d!.problems > 0 ? '${d.problems} solved' : 'Done') : '—', Icons.code, RKind.dsa.color,
            done, () => editDsa(context, day), kDone);
      }
    }
    if (!items.any((i) => i.id == 'sadhanaAm')) {
      final d = app.dsaOn(dkey(day));
      final done = d?.any ?? false;
      addChip('DSA', done ? 'Done' : '—', Icons.code, RKind.dsa.color, done, () => editDsa(context, day), kDone);
    }
    return SizedBox(
      height: 92,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: chips,
      ),
    );
  }

  Widget _routineRow(BuildContext context, RoutineBlock b, DateTime now) {
    final p = Pal.of(context);
    final m = now.hour * 60 + now.minute;
    final isNow = sameDay(day, now) && b.startMin <= m && m < b.endMin;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(fmtMin(b.startMin),
                style: TextStyle(color: isNow ? p.accent : p.muted, fontSize: 13, fontWeight: isNow ? FontWeight.w700 : FontWeight.w400)),
          ),
          Container(
            width: 4,
            height: 18,
            margin: const EdgeInsets.only(top: 1, right: 10),
            decoration: BoxDecoration(color: b.kind.color, borderRadius: BorderRadius.circular(2)),
          ),
          Expanded(
            child: Text(b.title,
                style: TextStyle(color: p.text, fontSize: 14, fontWeight: isNow ? FontWeight.w700 : FontWeight.w400)),
          ),
          Text(fmtDur(b.endMin - b.startMin), style: TextStyle(color: p.muted, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _classRow(BuildContext context, ClassSlot s) {
    final p = Pal.of(context);
    final c = app.courseById(s.courseId)!;
    final sq = app.isSurprise(c.id, day);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: AccentCard(
        accent: c.color,
        background: p.card,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 74,
              child: Text(fmtMin(s.startMin), style: TextStyle(color: p.muted, fontSize: 13)),
            ),
            Expanded(
              child: Text('${c.short} · ${s.kind}${s.room.isEmpty ? '' : ' · ${s.room}'}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.text, fontSize: 14.5, fontWeight: FontWeight.w500)),
            ),
            if (sq) const Pill('Surprise quiz?', color: kPartial, icon: Icons.bolt),
          ],
        ),
      ),
    );
  }

  Widget _taskTile(BuildContext context, Task t) {
    final p = Pal.of(context);
    final done = t.status == TaskStatus.done;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showTaskSheet(context, t),
        child: AccentCard(
          accent: t.cat.color,
          background: p.card,
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.title,
                        style: TextStyle(
                          color: done ? p.muted : p.text,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          decoration: done ? TextDecoration.lineThrough : null,
                        )),
                    const SizedBox(height: 3),
                    Text(taskSubtitle(t), style: TextStyle(color: p.muted, fontSize: 12.5)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusButtons(task: t),
            ],
          ),
        ),
      ),
    );
  }
}
