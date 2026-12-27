import 'package:flutter/material.dart';

import '../models.dart';
import 'common.dart';

const greensDark = [
  Color(0xFF1B1F27),
  Color(0xFF0E4429),
  Color(0xFF006D32),
  Color(0xFF26A641),
  Color(0xFF39D353),
];
const greensLight = [
  Color(0xFFE6E8EC),
  Color(0xFF9BE9A8),
  Color(0xFF40C463),
  Color(0xFF30A14E),
  Color(0xFF216E39),
];

List<Color> greensFor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? greensDark : greensLight;

/// GitHub-style grid: one column per week, one square per day, greener = more done.
class Heatmap extends StatefulWidget {
  final DateTime firstWeek; // any day in the first week shown
  final int weeks;
  final int Function(DateTime day) level; // -1 nothing, 0..4
  final DateTime? selected;
  final ValueChanged<DateTime>? onTap;
  final double cell;
  final bool showFuture; // draw empty outlines for days still to come
  const Heatmap({
    super.key,
    required this.firstWeek,
    required this.weeks,
    required this.level,
    this.selected,
    this.onTap,
    this.cell = 17,
    this.showFuture = false,
  });

  @override
  State<Heatmap> createState() => _HeatmapState();
}

class _HeatmapState extends State<Heatmap> {
  final ScrollController sc = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToToday());
  }

  void _scrollToToday() {
    if (!sc.hasClients) return;
    final start = weekStart(widget.firstWeek);
    final today = dateOnly(clockNow());
    final weeksIn = today.difference(start).inDays ~/ 7;
    final col = widget.cell + 3;
    final target = (weeksIn + 1) * col - sc.position.viewportDimension + col * 2;
    sc.jumpTo(target.clamp(0.0, sc.position.maxScrollExtent).toDouble());
  }

  @override
  void dispose() {
    sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final greens = greensFor(context);
    final start = weekStart(widget.firstWeek);
    final today = dateOnly(clockNow());
    final cell = widget.cell;
    const gap = 3.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 18, right: 6),
          child: Column(
            children: [
              for (var r = 0; r < 7; r++)
                SizedBox(
                  height: cell + gap,
                  child: Text(r.isEven ? wdShort[r] : '', style: TextStyle(fontSize: 9.5, color: p.muted)),
                ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            controller: sc,
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var w = 0; w < widget.weeks; w++) _week(p, greens, addDays(start, w * 7), today, cell, gap),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _week(Pal p, List<Color> greens, DateTime monday, DateTime today, double cell, double gap) {
    var label = '';
    for (var i = 0; i < 7; i++) {
      final d = addDays(monday, i);
      if (d.day == 1 || (label.isEmpty && monday == weekStart(widget.firstWeek) && i == 0)) {
        label = monShort[d.month - 1];
      }
    }
    return Padding(
      padding: EdgeInsets.only(right: gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 18,
            width: cell,
            child: OverflowBox(
              alignment: Alignment.topLeft,
              maxWidth: 40,
              child: Text(label, softWrap: false, style: TextStyle(fontSize: 9.5, color: p.muted)),
            ),
          ),
          for (var i = 0; i < 7; i++) _day(p, greens, addDays(monday, i), today, cell, gap),
        ],
      ),
    );
  }

  Widget _day(Pal p, List<Color> greens, DateTime d, DateTime today, double cell, double gap) {
    final future = d.isAfter(today);
    final lvl = widget.level(d);
    final sel = widget.selected != null && sameDay(d, widget.selected!);
    if (future && lvl < 0) {
      if (!widget.showFuture) return SizedBox(width: cell, height: cell + gap);
      return Container(
        width: cell,
        height: cell,
        margin: EdgeInsets.only(bottom: gap),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: p.line, width: 1),
        ),
      );
    }
    return GestureDetector(
      onTap: widget.onTap == null ? null : () => widget.onTap!(d),
      child: Container(
        width: cell,
        height: cell,
        margin: EdgeInsets.only(bottom: gap),
        decoration: BoxDecoration(
          color: lvl < 0 ? greens[0].withValues(alpha: 0.45) : greens[lvl.clamp(0, 4).toInt()],
          borderRadius: BorderRadius.circular(4),
          border: sel
              ? Border.all(color: p.text, width: 1.5)
              : (sameDay(d, today) ? Border.all(color: p.accent, width: 1.2) : null),
        ),
      ),
    );
  }
}

class HeatLegend extends StatelessWidget {
  final String less;
  final String more;
  const HeatLegend({super.key, this.less = 'Less', this.more = 'More'});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final greens = greensFor(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text('$less ', style: TextStyle(fontSize: 11, color: p.muted)),
        for (final g in greens)
          Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(color: g, borderRadius: BorderRadius.circular(3)),
          ),
        Text(' $more', style: TextStyle(fontSize: 11, color: p.muted)),
      ],
    );
  }
}

/// A small numbered stat card used on the progress screens.
class StatCard extends StatelessWidget {
  final String big;
  final String small;
  final Color? color;
  const StatCard(this.big, this.small, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(big, style: TextStyle(color: color ?? p.text, fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(small, style: TextStyle(color: p.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
