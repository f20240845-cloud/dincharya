import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models.dart';
import '../notifications.dart';
import '../store.dart';
import '../voice.dart';
import 'common.dart';
import 'log_view.dart' show LogItemsPage;

void _open(BuildContext context, Widget page) {
  Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
}

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget tile(IconData icon, String title, String sub, Widget page) => ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(sub, style: TextStyle(color: p.muted, fontSize: 12.5)),
          trailing: Icon(Icons.chevron_right, color: p.muted),
          onTap: () => _open(context, page),
        );
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => Scaffold(
        appBar: AppBar(titleSpacing: 16, title: const Text('More')),
        body: ListView(
          children: [
            tile(Icons.grid_on, 'Timetable', _timetableLine(), const TimetablePage()),
            tile(Icons.view_day_outlined, 'Daily routine', _routineLine(), const RoutinePage()),
            tile(Icons.checklist_rtl, 'Daily list rows', '${app.visibleLogItems.length} rows: wake, sleep, sadhana…',
                const LogItemsPage()),
            tile(Icons.school_outlined, 'Courses & abbreviations',
                app.courses.isEmpty ? 'Add courses like "Digital Design = DD"' : app.courses.map((c) => c.short).join(', '),
                const CoursesPage()),
            tile(Icons.record_voice_over_outlined, 'My words',
                '${app.vocab.length} corrections for speech-to-text', const VocabPage()),
            tile(Icons.auto_awesome_outlined, 'Manifestations', '${app.manifests.length} written',
                const ManifestPage()),
            tile(Icons.settings_outlined, 'Settings', 'Reminders, language, theme, backup',
                const SettingsPage()),
          ],
        ),
      ),
    );
  }
}

String _timetableLine() {
  final today = dkey(clockNow());
  final active = app.slots.where((s) => s.until == null || s.until!.compareTo(today) >= 0).length;
  return '$active class slots a week';
}

String _routineLine() {
  if (app.routine.isEmpty) return 'No routine yet';
  final f = app.settings.routineFrom;
  final u = app.settings.routineUntil;
  String d(String k) => k.isEmpty ? '' : '${parseKey(k).day} ${monShort[parseKey(k).month - 1]}';
  return '${app.routine.length} blocks a week${f.isEmpty && u.isEmpty ? '' : ', ${d(f)} – ${d(u)}'}';
}

// ---------------- courses ----------------

class CoursesPage extends StatelessWidget {
  const CoursesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Courses')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editCourse(context, null),
          icon: const Icon(Icons.add),
          label: const Text('Course'),
        ),
        body: app.courses.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                      'Add your courses and the short names you say out loud, for example '
                      'Digital Design with the abbreviation DD. The mic then understands "DD quiz".',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.muted, fontSize: 14.5, height: 1.4)),
                ),
              )
            : ListView(
                padding: const EdgeInsets.only(bottom: 90),
                children: [
                  for (final c in app.courses)
                    ListTile(
                      leading: CircleAvatar(backgroundColor: c.color, radius: 10),
                      title: Text(c.name),
                      subtitle: Text(
                          c.abbrs.isEmpty ? 'No abbreviations' : 'Say: ${c.abbrs.join(', ')}',
                          style: TextStyle(color: p.muted, fontSize: 12.5)),
                      trailing: app.isSurprise(c.id, clockNow())
                          ? const Icon(Icons.bolt, color: kPartial)
                          : null,
                      onTap: () => _editCourse(context, c),
                    ),
                ],
              ),
      ),
    );
  }
}

Future<void> _editCourse(BuildContext context, Course? existing) {
  final name = TextEditingController(text: existing?.name ?? '');
  final abbr = TextEditingController(text: existing?.abbrs.join(', ') ?? '');
  var color = existing?.colorIdx ?? (app.courses.length % coursePalette.length);
  var surprise = existing != null && app.isSurprise(existing.id, clockNow());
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
                Text(existing == null ? 'New course' : 'Edit course',
                    style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                TextField(
                  controller: name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Course name', hintText: 'Digital Design'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: abbr,
                  decoration: const InputDecoration(
                      labelText: 'Abbreviations (comma separated)', hintText: 'DD, CS F215'),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < coursePalette.length; i++)
                      GestureDetector(
                        onTap: () => setS(() => color = i),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: coursePalette[i],
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: color == i ? p.text : Colors.transparent, width: 2.5),
                          ),
                        ),
                      ),
                  ],
                ),
                if (existing != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: surprise,
                    onChanged: (v) => setS(() => surprise = v),
                    title: const Text('Surprise quiz may come this week'),
                    subtitle: Text('Marks every class of this course this week',
                        style: TextStyle(color: p.muted, fontSize: 12.5)),
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (existing != null)
                      TextButton(
                        onPressed: () {
                          app.deleteCourse(existing.id);
                          Navigator.pop(ctx);
                        },
                        child: const Text('Delete', style: TextStyle(color: kMissed)),
                      ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () {
                        final n = name.text.trim();
                        if (n.isEmpty) return;
                        final c = Course(
                          id: existing?.id ?? newId(),
                          name: n,
                          abbrs: abbr.text
                              .split(',')
                              .map((e) => e.trim())
                              .where((e) => e.isNotEmpty)
                              .toList(),
                          colorIdx: color,
                        );
                        app.saveCourse(c);
                        if (existing != null) app.setSurprise(c.id, clockNow(), surprise);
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

// ---------------- timetable ----------------

class TimetablePage extends StatelessWidget {
  const TimetablePage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Timetable'),
          actions: [
            TextButton(
              onPressed: () => _open(context, const CoursesPage()),
              child: const Text('Courses'),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            if (app.courses.isEmpty) {
              toast(context, 'Add a course first');
              _open(context, const CoursesPage());
            } else {
              _editSlot(context, null);
            }
          },
          icon: const Icon(Icons.add),
          label: const Text('Class'),
        ),
        body: app.slots.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                      'Add your weekly classes here. They appear in the calendar every week, '
                      'so tasks and surprise-quiz marks line up with them.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.muted, fontSize: 14.5, height: 1.4)),
                ),
              )
            : _body(context, p),
      ),
    );
  }

  Widget _body(BuildContext context, Pal p) {
    final today = dkey(clockNow());
    final active = app.slots.where((s) => s.until == null || s.until!.compareTo(today) >= 0).toList();
    final ended = app.slots.where((s) => s.until != null && s.until!.compareTo(today) < 0).toList();
    return ListView(
      padding: const EdgeInsets.only(bottom: 90),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text('After registration, tap a lab or tutorial to change its section time.',
              style: TextStyle(color: p.muted, fontSize: 13)),
        ),
        const SectionTitle('No-class weeks'),
        for (final b in app.settings.classBreaks)
          ListTile(
            dense: true,
            leading: const Icon(Icons.event_busy_outlined),
            title: Text(b.label.isEmpty ? 'Break' : b.label),
            subtitle: Text('${fmtDate(parseKey(b.from))} – ${fmtDate(parseKey(b.until))}',
                style: TextStyle(color: p.muted, fontSize: 12.5)),
            trailing: IconButton(
              tooltip: 'Remove',
              icon: const Icon(Icons.close, size: 18),
              onPressed: () {
                app.settings.classBreaks.remove(b);
                app.touch();
              },
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add a no-class week'),
              onPressed: () => _addBreak(context),
            ),
          ),
        ),
        for (var wd = 1; wd <= 7; wd++)
          if (active.any((s) => s.weekday == wd)) ...[
            SectionTitle(wdLong[wd - 1]),
            for (final s in (active.where((s) => s.weekday == wd).toList()
              ..sort((a, b) => a.startMin.compareTo(b.startMin))))
              _slotTile(context, s, p),
          ],
        if (ended.isNotEmpty)
          ExpansionTile(
            title: Text('Ended (${ended.length})', style: TextStyle(color: p.muted, fontSize: 14)),
            children: [
              for (final s in (ended..sort((a, b) => a.weekday != b.weekday ? a.weekday.compareTo(b.weekday) : a.startMin.compareTo(b.startMin))))
                _slotTile(context, s, p),
            ],
          ),
      ],
    );
  }

  Future<void> _addBreak(BuildContext context) async {
    final from = await pickDate(context, clockNow());
    if (from == null || !context.mounted) return;
    final until = await pickDate(context, from);
    if (until == null || !context.mounted) return;
    final c = TextEditingController(text: 'No classes');
    final label = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Name'),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Add')),
        ],
      ),
    );
    if (label == null) return;
    final a = dkey(from);
    final b = dkey(until);
    app.settings.classBreaks.add(DateSpan(from: a.compareTo(b) <= 0 ? a : b, until: a.compareTo(b) <= 0 ? b : a, label: label.trim()));
    app.touch();
  }

  Widget _slotTile(BuildContext context, ClassSlot s, Pal p) {
    final c = app.courseById(s.courseId);
    return ListTile(
      dense: true,
      leading: CircleAvatar(backgroundColor: c?.color ?? p.muted, radius: 8),
      title: Text('${c?.name ?? 'Deleted course'} · ${s.kind}',
          style: TextStyle(color: p.text, fontSize: 14.5)),
      subtitle: Text(
          '${wdShort[s.weekday - 1]} ${fmtMin(s.startMin)} – ${fmtMin(s.endMin)}${s.room.isEmpty ? '' : ' · ${s.room}'}'
          '${_rangeText(s)}',
          style: TextStyle(color: p.muted, fontSize: 12.5)),
      onTap: () => _editSlot(context, s),
    );
  }
}

String _rangeText(ClassSlot s) {
  String d(String k) => '${parseKey(k).day} ${monShort[parseKey(k).month - 1]}';
  if (s.from == null && s.until == null) return '';
  if (s.from != null && s.until != null) return ' · ${d(s.from!)} – ${d(s.until!)}';
  if (s.from != null) return ' · from ${d(s.from!)}';
  return ' · until ${d(s.until!)}';
}

Future<void> _editSlot(BuildContext context, ClassSlot? existing) {
  var courseId = existing?.courseId ?? app.courses.first.id;
  // New classes default to the dates of the semester you're in (or about to start).
  String? from = existing?.from;
  String? until = existing?.until;
  if (existing == null) {
    final today = dkey(clockNow());
    for (final s in app.slots) {
      if (s.until != null && s.until!.compareTo(today) >= 0) {
        from = s.from;
        until = s.until;
        break;
      }
    }
  }
  final days = <int>{existing?.weekday ?? clockNow().weekday};
  var start = existing?.startMin ?? 9 * 60;
  var end = existing?.endMin ?? 9 * 60 + 50;
  var kind = existing?.kind ?? 'Lecture';
  final room = TextEditingController(text: existing?.room ?? '');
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
                Text(existing == null ? 'New class' : 'Edit class',
                    style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final c in app.courses)
                      ChoiceChip(
                        avatar: CircleAvatar(backgroundColor: c.color, radius: 6),
                        label: Text(c.short),
                        selected: courseId == c.id,
                        onSelected: (_) => setS(() => courseId = c.id),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(existing == null ? 'Days (pick all that apply)' : 'Day',
                    style: TextStyle(color: p.muted, fontSize: 12.5)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    for (var wd = 1; wd <= 7; wd++)
                      FilterChip(
                        label: Text(wdShort[wd - 1]),
                        selected: days.contains(wd),
                        onSelected: (v) => setS(() {
                          if (existing != null) {
                            days
                              ..clear()
                              ..add(wd);
                          } else if (v) {
                            days.add(wd);
                          } else {
                            days.remove(wd);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final m = await pickMinutes(ctx, start);
                          if (m != null) {
                            setS(() {
                              final len = end - start;
                              start = m;
                              end = (m + (len > 0 ? len : 50)).clamp(0, 1439).toInt();
                            });
                          }
                        },
                        child: Text('Starts ${fmtMin(start)}'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final m = await pickMinutes(ctx, end);
                          if (m != null) setS(() => end = m);
                        },
                        child: Text('Ends ${fmtMin(end)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final k in const ['Lecture', 'Tutorial', 'Lab'])
                      ChoiceChip(
                        label: Text(k),
                        selected: kind == k,
                        onSelected: (_) => setS(() => kind = k),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: room,
                  decoration: const InputDecoration(labelText: 'Room (optional)'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final d = await pickDate(ctx, from == null ? clockNow() : parseKey(from!));
                          if (d != null) setS(() => from = dkey(d));
                        },
                        child: Text(from == null ? 'From: always' : 'From ${fmtDate(parseKey(from!))}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final d = await pickDate(ctx, until == null ? clockNow() : parseKey(until!));
                          if (d != null) setS(() => until = dkey(d));
                        },
                        child: Text(until == null ? 'Until: no end' : 'Until ${fmtDate(parseKey(until!))}'),
                      ),
                    ),
                  ],
                ),
                if (from != null || until != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => setS(() {
                        from = null;
                        until = null;
                      }),
                      child: const Text('Every week, no dates'),
                    ),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (existing != null)
                      TextButton(
                        onPressed: () {
                          app.deleteSlot(existing.id);
                          Navigator.pop(ctx);
                        },
                        child: const Text('Delete', style: TextStyle(color: kMissed)),
                      ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () {
                        if (days.isEmpty) return;
                        if (end <= start) {
                          toast(ctx, 'End time must be after the start time');
                          return;
                        }
                        var first = true;
                        for (final wd in days) {
                          app.saveSlot(ClassSlot(
                            id: (existing != null && first) ? existing.id : newId(),
                            courseId: courseId,
                            weekday: wd,
                            startMin: start,
                            endMin: end,
                            kind: kind,
                            room: room.text.trim(),
                            from: from,
                            until: until,
                          ));
                          first = false;
                        }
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

// ---------------- my words ----------------

class VocabPage extends StatelessWidget {
  const VocabPage({super.key});

  Future<void> _edit(BuildContext context, String? key) {
    final heard = TextEditingController(text: key ?? '');
    final means = TextEditingController(text: key == null ? '' : app.vocab[key] ?? '');
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(key == null ? 'Add a word' : 'Edit word'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: heard,
              decoration: const InputDecoration(labelText: 'When the mic writes', hintText: 'didi'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: means,
              decoration: const InputDecoration(labelText: 'Replace it with', hintText: 'DD'),
            ),
          ],
        ),
        actions: [
          if (key != null)
            TextButton(
              onPressed: () {
                app.vocab.remove(key);
                app.touch();
                Navigator.pop(ctx);
              },
              child: const Text('Delete', style: TextStyle(color: kMissed)),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final h = heard.text.trim();
              final m = means.text.trim();
              if (h.isEmpty || m.isEmpty) return;
              if (key != null && key != h) app.vocab.remove(key);
              app.vocab[h] = m;
              app.touch();
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final keys = app.vocab.keys.toList()..sort();
        return Scaffold(
          appBar: AppBar(title: const Text('My words')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _edit(context, null),
            icon: const Icon(Icons.add),
            label: const Text('Word'),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(
                    'When speech-to-text keeps writing a word wrongly, add it here and it is '
                    'fixed automatically in tasks and the journal. Names, course nicknames and '
                    'Hinglish words work well.',
                    style: TextStyle(color: p.muted, fontSize: 13.5, height: 1.4)),
              ),
              for (final k in keys)
                ListTile(
                  title: Text('$k  →  ${app.vocab[k]}'),
                  onTap: () => _edit(context, k),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------- manifestations ----------------

class ManifestPage extends StatelessWidget {
  const ManifestPage({super.key});

  Future<void> _edit(BuildContext context, Manifestation? m) {
    final c = TextEditingController(text: m?.text ?? '');
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(m == null ? 'New manifestation' : 'Edit'),
        content: TextField(
          controller: c,
          autofocus: true,
          minLines: 3,
          maxLines: 8,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Write it as if it is already true'),
        ),
        actions: [
          if (m != null)
            TextButton(
              onPressed: () {
                app.deleteManifest(m.id);
                Navigator.pop(ctx);
              },
              child: const Text('Delete', style: TextStyle(color: kMissed)),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final t = c.text.trim();
              if (t.isEmpty) return;
              app.saveManifest(Manifestation(
                id: m?.id ?? newId(),
                text: t,
                created: m?.created ?? dkey(clockNow()),
                pinned: m?.pinned ?? false,
              ));
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Manifestations')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _edit(context, null),
          icon: const Icon(Icons.add),
          label: const Text('Write'),
        ),
        body: app.manifests.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                      'Write what you are working towards. Pinned ones show at the top of your '
                      'day as a reminder.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.muted, fontSize: 14.5, height: 1.4)),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                children: [
                  for (final m in app.manifests)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _edit(context, m),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: LinearGradient(colors: [
                              const Color(0xFFAB47BC).withValues(alpha: 0.24),
                              const Color(0xFF5B8DEF).withValues(alpha: 0.18),
                            ]),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(m.text,
                                        style: TextStyle(color: p.text, fontSize: 16, height: 1.4)),
                                    const SizedBox(height: 6),
                                    Text(m.created.isEmpty ? '' : fmtDate(parseKey(m.created)),
                                        style: TextStyle(color: p.muted, fontSize: 11.5)),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: m.pinned ? 'Unpin' : 'Pin to my day',
                                icon: Icon(m.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                                    color: m.pinned ? p.accent : p.muted, size: 20),
                                onPressed: () {
                                  m.pinned = !m.pinned;
                                  app.touch();
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

// ---------------- settings ----------------

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _lead(BuildContext context, Cat cat) async {
    final s = app.settings;
    final cur = s.leadDays[cat.name] ?? 7;
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('${cat.label}: study task how early?'),
        children: [
          for (final d in const [0, 1, 2, 3, 5, 7, 10, 14, 21, 30])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, d),
              child: Text(d == 0 ? 'Do not add one' : '$d day${d == 1 ? '' : 's'} before',
                  style: TextStyle(fontWeight: d == cur ? FontWeight.w700 : FontWeight.w400)),
            ),
        ],
      ),
    );
    if (v != null) {
      s.leadDays[cat.name] = v;
      app.touch();
    }
  }

  Future<void> _export(BuildContext context) async {
    try {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/dincharya-backup-${dkey(clockNow())}.json');
      await f.writeAsString(app.exportJson());
      await SharePlus.instance.share(ShareParams(files: [XFile(f.path)], text: 'Dincharya backup'));
    } catch (e) {
      if (context.mounted) toast(context, 'Could not export: $e');
    }
  }

  Future<void> _import(BuildContext context) async {
    final c = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Paste the contents of a backup file. This replaces everything in the app.'),
            const SizedBox(height: 10),
            TextField(controller: c, minLines: 3, maxLines: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () async {
                  final d = await Clipboard.getData('text/plain');
                  c.text = d?.text ?? '';
                },
                child: const Text('Paste from clipboard'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Restore')),
        ],
      ),
    );
    if (raw == null || raw.trim().isEmpty) return;
    final ok = app.importJson(raw);
    if (context.mounted) toast(context, ok ? 'Backup restored' : 'That is not a valid backup');
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final s = app.settings;
        Text sub(String t) => Text(t, style: TextStyle(color: p.muted, fontSize: 12.5));
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              const SectionTitle('Reminders'),
              ListTile(
                title: const Text('Allow notifications'),
                subtitle: sub('Needed once so reminders can appear'),
                trailing: const Icon(Icons.notifications_active_outlined),
                onTap: () async {
                  final ok = await Notifier.requestPermission();
                  if (ok) await Notifier.showNow('Reminders are on', 'This is how a reminder looks.');
                  if (context.mounted) {
                    toast(context, ok ? 'Notifications allowed' : 'Notifications are blocked in Android settings');
                  }
                },
              ),
              ListTile(
                title: const Text('Study reminder time'),
                subtitle: sub('For the study task added before a quiz, test or exam'),
                trailing: Text(fmtMin(s.studyReminderMin), style: TextStyle(color: p.accent)),
                onTap: () async {
                  final m = await pickMinutes(context, s.studyReminderMin);
                  if (m != null) {
                    s.studyReminderMin = m;
                    app.touch();
                  }
                },
              ),
              for (final c in const [Cat.quiz, Cat.labTest, Cat.midsem, Cat.compre, Cat.assignment])
                ListTile(
                  dense: true,
                  title: Text('${c.label}: add study task'),
                  trailing: Text(
                      (s.leadDays[c.name] ?? 7) == 0 ? 'Off' : '${s.leadDays[c.name] ?? 7} days before',
                      style: TextStyle(color: p.accent)),
                  onTap: () => _lead(context, c),
                ),
              ListTile(
                title: const Text('Remind before a timed task'),
                trailing: Text('${s.taskLeadMin} min', style: TextStyle(color: p.accent)),
                onTap: () async {
                  final v = await showDialog<int>(
                    context: context,
                    builder: (ctx) => SimpleDialog(
                      title: const Text('Remind me'),
                      children: [
                        for (final d in const [0, 5, 10, 15, 30, 60])
                          SimpleDialogOption(
                            onPressed: () => Navigator.pop(ctx, d),
                            child: Text(d == 0 ? 'At the start time' : '$d minutes before'),
                          ),
                      ],
                    ),
                  );
                  if (v != null) {
                    s.taskLeadMin = v;
                    app.touch();
                  }
                },
              ),
              SwitchListTile(
                title: const Text('Evening review'),
                subtitle: sub('Asks which day to add unfinished tasks to'),
                value: s.reviewOn,
                onChanged: (v) {
                  s.reviewOn = v;
                  app.touch();
                },
              ),
              if (s.reviewOn)
                ListTile(
                  dense: true,
                  title: const Text('Review time'),
                  trailing: Text(fmtMin(s.reviewMin), style: TextStyle(color: p.accent)),
                  onTap: () async {
                    final m = await pickMinutes(context, s.reviewMin);
                    if (m != null) {
                      s.reviewMin = m;
                      app.touch();
                    }
                  },
                ),
              SwitchListTile(
                title: const Text('Routine reminders'),
                subtitle: sub('Morning sadhana, DSA, close the books, night sadhana, wind down'),
                value: s.routineReminders,
                onChanged: (v) {
                  s.routineReminders = v;
                  app.touch();
                },
              ),
              ListTile(
                title: const Text('"DSA not done yet" reminder'),
                subtitle: sub('Only on days DSA isn\'t logged'),
                trailing: Text(s.dsaNudgeMin == null ? 'Off' : fmtMin(s.dsaNudgeMin!), style: TextStyle(color: p.accent)),
                onTap: () async {
                  final m = await pickMinutes(context, s.dsaNudgeMin ?? 18 * 60);
                  s.dsaNudgeMin = m;
                  app.touch();
                },
              ),
              ListTile(
                title: const Text('Journal reminder'),
                subtitle: sub('Five lines after lunch, only if not written yet. Cancel the picker to turn it off.'),
                trailing: Text(s.journalReminderMin == null ? 'Off' : fmtMin(s.journalReminderMin!),
                    style: TextStyle(color: p.accent)),
                onTap: () async {
                  final m = await pickMinutes(context, s.journalReminderMin ?? 13 * 60 + 25);
                  s.journalReminderMin = m;
                  app.touch();
                },
              ),
              SwitchListTile(
                title: const Text('Class reminders'),
                subtitle: sub('10 minutes before each class in the timetable'),
                value: s.classReminders,
                onChanged: (v) {
                  s.classReminders = v;
                  app.touch();
                },
              ),
              const SectionTitle('Speech'),
              for (final e in speechModes.entries)
                RadioListTile<String>(
                  value: e.key,
                  groupValue: s.speechMode,
                  onChanged: (v) {
                    s.speechMode = v ?? 'google';
                    app.touch();
                  },
                  title: Text(e.value + (e.key == 'google' ? ' (recommended)' : '')),
                  subtitle: Text(speechModeHelp[e.key]!, style: TextStyle(color: p.muted, fontSize: 12.5)),
                ),
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: const Text('Use ChatGPT or Claude to dictate'),
                subtitle: sub('Speak in their text box, select the words, then tap "Add to Dincharya" '
                    '(or Share → Dincharya). The text lands in the mic sheet.'),
              ),
              ListTile(
                title: const Text('Speech language'),
                subtitle: sub('English (India) also handles Hinglish written in English letters'),
                trailing: Text(s.speechLocale == 'hi_IN' ? 'हिंदी' : 'English / Hinglish',
                    style: TextStyle(color: p.accent)),
                onTap: () {
                  s.speechLocale = s.speechLocale == 'hi_IN' ? 'en_IN' : 'hi_IN';
                  app.touch();
                },
              ),
              const SectionTitle('Appearance'),
              ListTile(
                title: const Text('Theme'),
                trailing: Text(s.theme[0].toUpperCase() + s.theme.substring(1),
                    style: TextStyle(color: p.accent)),
                onTap: () {
                  const order = ['dark', 'light', 'system'];
                  s.theme = order[(order.indexOf(s.theme) + 1) % order.length];
                  app.touch();
                },
              ),
              const SectionTitle('Backup'),
              ListTile(
                leading: const Icon(Icons.upload_file_outlined),
                title: const Text('Export backup'),
                subtitle: sub('Share a file with all tasks, timetable and journal'),
                onTap: () => _export(context),
              ),
              ListTile(
                leading: const Icon(Icons.restore),
                title: const Text('Restore backup'),
                onTap: () => _import(context),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------- daily routine ----------------

class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});

  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> {
  int wd = clockNow().weekday;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final s = app.settings;
        final blocks = app.routineForWeekday(wd);
        String d(String k) => k.isEmpty ? 'open' : fmtDate(parseKey(k));
        return Scaffold(
          appBar: AppBar(title: const Text('Daily routine')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _editBlock(context, null, wd),
            icon: const Icon(Icons.add),
            label: const Text('Block'),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                    'From your "Routine for 3-2" page: lights out 11 pm, up at 6 on class days, bath then sadhana, '
                    'DSA at nine. Classes come from the timetable.',
                    style: TextStyle(color: p.muted, fontSize: 13, height: 1.4)),
              ),
              SwitchListTile(
                title: const Text('Show in calendar'),
                value: s.showRoutine,
                onChanged: (v) {
                  s.showRoutine = v;
                  app.touch();
                },
              ),
              SwitchListTile(
                title: const Text('Reminders for marked blocks'),
                value: s.routineReminders,
                onChanged: (v) {
                  s.routineReminders = v;
                  app.touch();
                },
              ),
              ListTile(
                title: const Text('Runs'),
                subtitle: Text('${d(s.routineFrom)} – ${d(s.routineUntil)}', style: TextStyle(color: p.muted)),
                trailing: const Icon(Icons.date_range),
                onTap: () async {
                  final a = await pickDate(context, s.routineFrom.isEmpty ? clockNow() : parseKey(s.routineFrom));
                  if (a == null || !context.mounted) return;
                  final b = await pickDate(context, s.routineUntil.isEmpty ? a : parseKey(s.routineUntil));
                  if (b == null) return;
                  final x = dkey(a);
                  final y = dkey(b);
                  s.routineFrom = x.compareTo(y) <= 0 ? x : y;
                  s.routineUntil = x.compareTo(y) <= 0 ? y : x;
                  app.touch();
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Wrap(
                  spacing: 6,
                  children: [
                    for (var i = 1; i <= 7; i++)
                      ChoiceChip(
                        label: Text(wdShort[i - 1]),
                        selected: wd == i,
                        onSelected: (_) => setState(() => wd = i),
                      ),
                  ],
                ),
              ),
              if (blocks.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Nothing on ${wdLong[wd - 1]} yet.', style: TextStyle(color: p.muted)),
                ),
              for (final b in blocks)
                ListTile(
                  dense: true,
                  leading: Container(
                    width: 6,
                    height: 34,
                    decoration: BoxDecoration(color: b.kind.color, borderRadius: BorderRadius.circular(3)),
                  ),
                  title: Text(b.title, style: TextStyle(color: p.text, fontSize: 14.5)),
                  subtitle: Text('${fmtMin(b.startMin)} – ${fmtClock(b.endMin)} · ${b.kind.label}',
                      style: TextStyle(color: p.muted, fontSize: 12.5)),
                  trailing: b.remind ? Icon(Icons.notifications_active_outlined, size: 18, color: p.muted) : null,
                  onTap: () => _editBlock(context, b, wd),
                ),
            ],
          ),
        );
      },
    );
  }
}

Future<void> _editBlock(BuildContext context, RoutineBlock? existing, int weekday) {
  final b = existing?.copy() ??
      RoutineBlock(id: newId(), weekday: weekday, startMin: 18 * 60, endMin: 19 * 60, kind: RKind.study, title: '');
  final title = TextEditingController(text: b.title);
  final note = TextEditingController(text: b.note);
  final days = <int>{weekday};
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
                Text(existing == null ? 'New routine block' : 'Edit routine block',
                    style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                TextField(
                  controller: title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'What'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final m = await pickMinutes(ctx, b.startMin % 1440);
                          if (m != null) {
                            setS(() {
                              final len = b.endMin - b.startMin;
                              b.startMin = m;
                              b.endMin = (m + (len > 0 ? len : 30)).clamp(0, 1440).toInt();
                            });
                          }
                        },
                        child: Text('Starts ${fmtMin(b.startMin)}'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final m = await pickMinutes(ctx, b.endMin % 1440);
                          if (m != null) setS(() => b.endMin = m == 0 ? 1440 : m);
                        },
                        child: Text('Ends ${fmtClock(b.endMin)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final k in RKind.values)
                      ChoiceChip(
                        avatar: CircleAvatar(backgroundColor: k.color, radius: 6),
                        label: Text(k.label),
                        selected: b.kind == k,
                        onSelected: (_) => setS(() => b.kind = k),
                      ),
                  ],
                ),
                if (existing == null) ...[
                  const SizedBox(height: 12),
                  Text('Days', style: TextStyle(color: p.muted, fontSize: 12.5)),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (var i = 1; i <= 7; i++)
                        FilterChip(
                          label: Text(wdShort[i - 1]),
                          selected: days.contains(i),
                          onSelected: (v) => setS(() => v ? days.add(i) : days.remove(i)),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: note,
                  minLines: 1,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Note (optional)'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: b.remind,
                  onChanged: (v) => setS(() => b.remind = v),
                  title: const Text('Remind me when it starts'),
                ),
                Row(
                  children: [
                    if (existing != null)
                      TextButton(
                        onPressed: () {
                          app.deleteRoutineBlock(existing.id);
                          Navigator.pop(ctx);
                        },
                        child: const Text('Delete', style: TextStyle(color: kMissed)),
                      ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () {
                        final t = title.text.trim();
                        if (t.isEmpty || b.endMin <= b.startMin) {
                          toast(ctx, t.isEmpty ? 'Give it a name' : 'End must be after start');
                          return;
                        }
                        b.title = t;
                        b.note = note.text.trim();
                        if (existing != null) {
                          app.saveRoutineBlock(b);
                        } else {
                          for (final d in days) {
                            final x = b.copy()
                              ..id = newId()
                              ..weekday = d;
                            app.saveRoutineBlock(x);
                          }
                        }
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
