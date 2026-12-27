import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../journal_rules.dart';
import '../log_parser.dart';
import '../models.dart';
import '../parser.dart';
import '../store.dart';
import '../voice.dart';
import 'common.dart';

/// Mic sheet: speak, type or paste; see the tasks, daily-list entries and DSA it understood.
Future<void> showVoiceSheet(BuildContext context, {String? initialText, bool listen = true}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _VoiceSheet(initialText: initialText, listen: listen && initialText == null),
  );
}

const localeNames = {'en_IN': 'English / Hinglish', 'hi_IN': 'हिंदी'};

class _VoiceSheet extends StatefulWidget {
  final String? initialText;
  final bool listen;
  const _VoiceSheet({this.initialText, this.listen = true});

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet> {
  final TextEditingController ctl = TextEditingController();
  final FocusNode focus = FocusNode();
  String parsedFor = '\u0000';
  SmartResult result = const SmartResult([], [], null, '');
  bool listening = false;

  @override
  void initState() {
    super.initState();
    ctl.text = widget.initialText ?? '';
    ctl.addListener(_reparse);
    _reparse();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.listen) _mic();
    });
  }

  @override
  void dispose() {
    ctl.dispose();
    focus.dispose();
    super.dispose();
  }

  void _reparse() {
    if (ctl.text == parsedFor) return;
    parsedFor = ctl.text;
    setState(() {
      result = smartParse(
        ctl.text,
        now: clockNow(),
        courses: app.courses,
        vocab: app.vocab,
        items: app.logItems,
        existing: (id, date) => app.logValue(id, date),
      );
    });
  }

  void _append(String t) {
    final cur = ctl.text.trim();
    final joined = cur.isEmpty ? t : '$cur. $t';
    ctl.value = TextEditingValue(text: joined, selection: TextSelection.collapsed(offset: joined.length));
  }

  Future<void> _mic() async {
    if (Voice.keyboardMode) {
      focus.requestFocus();
      toast(context, 'Tap the mic on your keyboard and speak');
      return;
    }
    setState(() => listening = true);
    final t = await listenOnce(context, prompt: 'Tell me your tasks');
    if (!mounted) return;
    setState(() => listening = false);
    if (t != null) _append(t);
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    final t = d?.text?.trim() ?? '';
    if (!mounted) return;
    if (t.isEmpty) {
      toast(context, 'Clipboard is empty');
      return;
    }
    _append(t);
  }

  Future<void> _switchLocale() async {
    app.settings.speechLocale = app.settings.speechLocale == 'en_IN' ? 'hi_IN' : 'en_IN';
    app.touch();
    setState(() {});
  }

  int get _count => result.tasks.length + result.logs.length + (result.dsa == null ? 0 : 1);

  void _add() {
    final msg = app.commitSmart(result.tasks, result.logs, result.dsa);
    Navigator.pop(context);
    toast(context, msg);
  }

  void _toJournal() {
    final text = ctl.text.trim();
    if (text.isEmpty) return;
    app.addJournalBlocks(dkey(clockNow()), sortJournal(text, vocab: app.vocab));
    Navigator.pop(context);
    toast(context, 'Saved to today\'s journal notes');
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final now = clockNow();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(listening ? 'Listening…' : 'Tell me your tasks',
                        style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w600)),
                  ),
                  Pill(localeNames[app.settings.speechLocale] ?? app.settings.speechLocale,
                      color: p.accent, icon: Icons.translate, onTap: _switchLocale),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                  'Tasks: "DD quiz next Friday at 5 pm". Daily list: "6:15 pe utha, 7 baje sadhana ki". '
                  'DSA: "aaj DSA ke 3 question kiye".',
                  style: TextStyle(color: p.muted, fontSize: 12.5, height: 1.35)),
              const SizedBox(height: 12),
              TextField(
                controller: ctl,
                focusNode: focus,
                minLines: 2,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Speak, type, or paste from ChatGPT / Claude'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.content_paste, size: 18),
                    label: const Text('Paste'),
                    onPressed: _paste,
                  ),
                  if (ctl.text.trim().isNotEmpty)
                    TextButton.icon(
                      icon: const Icon(Icons.book_outlined, size: 18),
                      label: const Text('Journal'),
                      onPressed: _toJournal,
                    ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _mic,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: listening ? 70 : 60,
                      height: listening ? 70 : 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: listening ? kMissed : p.accent,
                        boxShadow: [
                          if (listening)
                            BoxShadow(color: kMissed.withValues(alpha: 0.45), blurRadius: 20, spreadRadius: 3),
                        ],
                      ),
                      child: Icon(Voice.keyboardMode ? Icons.keyboard_voice : Icons.mic,
                          size: 30, color: const Color(0xFF0F1115)),
                    ),
                  ),
                ],
              ),
              if (_count > 0) ...[
                const SizedBox(height: 10),
                Text('I understood', style: TextStyle(color: p.muted, fontSize: 12.5)),
              ],
              for (var i = 0; i < result.logs.length; i++) _logCard(context, i),
              if (result.dsa != null) _dsaCard(context),
              for (var i = 0; i < result.tasks.length; i++) _draftCard(context, i, now),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _count == 0 ? null : _add,
                  child: Text(_count == 0 ? 'Nothing to add yet' : 'Add $_count item${_count == 1 ? '' : 's'}'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _logCard(BuildContext context, int i) {
    final p = Pal.of(context);
    final l = result.logs[i];
    final item = app.logItem(l.itemId);
    if (item == null) return const SizedBox.shrink();
    final now = clockNow();
    final day = parseKey(l.date);
    final when = item.previousNight
        ? (sameDay(day, now) ? 'tonight' : 'last night')
        : relDate(day, now).toLowerCase();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: AccentCard(
        accent: item.colour,
        background: p.card2,
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          children: [
            Icon(item.iconData, size: 20, color: item.colour),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${item.name} · $when',
                      style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (l.value.t != null)
                        Pill(fmtClock(l.value.t!), color: item.colour, icon: Icons.schedule, onTap: () async {
                          final x = await pickMinutes(context, l.value.t! % 1440);
                          if (x == null) return;
                          setState(() {
                            l.value.t = (item.previousNight && x < item.winStart) ? x + 1440 : x;
                          });
                        }),
                      if (l.value.m != null) Pill(fmtDur(l.value.m!), color: item.colour, icon: Icons.timer_outlined),
                      if (l.value.n != null)
                        Pill(item.type == LogType.rating ? 'Mood ${l.value.n}/5' : '${l.value.n}', color: item.colour),
                      if (l.value.yes != null)
                        Pill(l.value.yes! ? 'Done' : 'Not done', color: l.value.yes! ? kDone : kMissed),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove',
              icon: Icon(Icons.close, size: 18, color: p.muted),
              onPressed: () => setState(() => result.logs.removeAt(i)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dsaCard(BuildContext context) {
    final p = Pal.of(context);
    final d = result.dsa!;
    final bits = <String>[
      if (d.problems != null) '${d.problems} problem${d.problems == 1 ? '' : 's'}',
      if (d.minutes != null) fmtDur(d.minutes!),
      if (d.topic.isNotEmpty) d.topic,
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: AccentCard(
        accent: RKind.dsa.color,
        background: p.card2,
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          children: [
            Icon(Icons.code, size: 20, color: RKind.dsa.color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DSA done · ${relDate(parseKey(d.date), clockNow()).toLowerCase()}',
                      style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w600)),
                  if (bits.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(bits.join(' · '), style: TextStyle(color: p.muted, fontSize: 13)),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove',
              icon: Icon(Icons.close, size: 18, color: p.muted),
              onPressed: () => setState(() => result = SmartResult(result.tasks, result.logs, null, result.rest)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _draftCard(BuildContext context, int i, DateTime now) {
    final p = Pal.of(context);
    final d = result.tasks[i];
    final c = app.courseById(d.courseId);
    final weekOf = weekStart(d.date);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: AccentCard(
        accent: d.cat.color,
        background: p.card2,
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      d.surprise ? 'Watch for a surprise quiz${c != null ? ' in ${c.short}' : ''}' : d.title,
                      style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  if (d.surprise)
                    Text(
                        c == null
                            ? 'I could not tell which course. Add its abbreviation under More → Courses.'
                            : 'Marks every ${c.short} class in the week of ${weekOf.day} ${monShort[weekOf.month - 1]}.',
                        style: TextStyle(color: p.muted, fontSize: 12.5))
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Pill(relDate(d.date, now), color: p.accent, icon: Icons.event, onTap: () async {
                          final x = await pickDate(context, d.date);
                          if (x != null) setState(() => d.date = dateOnly(x));
                        }),
                        Pill(d.startMin == null ? 'Any time' : fmtMin(d.startMin!),
                            color: p.accent, icon: Icons.schedule, onTap: () async {
                          final x = await pickMinutes(context, d.startMin ?? 17 * 60);
                          if (x != null) setState(() => d.startMin = x);
                        }),
                        PopupMenuButton<Cat>(
                          tooltip: 'Change type',
                          onSelected: (v) => setState(() => d.cat = v),
                          itemBuilder: (_) => [
                            for (final k in Cat.values) PopupMenuItem(value: k, child: Text(k.label)),
                          ],
                          child: Pill(d.cat.label, color: d.cat.color, icon: d.cat.icon),
                        ),
                        if (c != null) Pill(c.short, color: c.color),
                      ],
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove',
              icon: Icon(Icons.close, size: 18, color: p.muted),
              onPressed: () => setState(() => result.tasks.removeAt(i)),
            ),
          ],
        ),
      ),
    );
  }
}
