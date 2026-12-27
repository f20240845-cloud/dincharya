import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'speech.dart';
import 'store.dart';

/// The Android side: Google's voice typing popup and text shared into the app.
class Voice {
  static const MethodChannel _ch = MethodChannel('dincharya/native');

  static String get language => app.settings.speechLocale == 'hi_IN' ? 'hi-IN' : 'en-IN';

  static bool get keyboardMode => app.settings.speechMode == 'keyboard';

  /// Opens Google's (or the phone's default) voice typing popup. Null if cancelled.
  static Future<String?> popup({String prompt = 'Speak now'}) {
    return _ch.invokeMethod<String>('recognize', {
      'language': language,
      'prompt': prompt,
      'google': app.settings.speechMode != 'system',
    });
  }

  /// Text that arrived from another app ("Add to Dincharya" or Share), once.
  static Future<String?> takeShared() async {
    try {
      final t = await _ch.invokeMethod<String>('takeShared');
      return (t == null || t.trim().isEmpty) ? null : t.trim();
    } catch (_) {
      return null;
    }
  }
}

const speechModes = <String, String>{
  'google': 'Google voice typing',
  'system': "Phone's default voice app",
  'keyboard': "Keyboard's mic (Samsung or Gboard)",
  'continuous': 'Keep listening (in-app)',
};

const speechModeHelp = <String, String>{
  'google': 'Opens the same speech engine as Gboard. Best free option for Hinglish. Stops when you pause.',
  'system': 'Lets your phone pick the voice app, for example Samsung if Google is not installed.',
  'keyboard': 'Opens the text box with the keyboard. Tap the mic on your keyboard and talk as long as you like.',
  'continuous': 'The older built-in listener. Keeps going through pauses, but may be less accurate.',
};

/// Listens once with the mic chosen in Settings and returns the words, or null.
/// In keyboard mode it returns null; callers focus their text box instead.
Future<String?> listenOnce(BuildContext context, {String prompt = 'Speak now'}) async {
  final mode = app.settings.speechMode;
  if (mode == 'keyboard') return null;
  if (mode == 'continuous') return _listenInApp(context);
  try {
    final r = await Voice.popup(prompt: prompt);
    return (r == null || r.trim().isEmpty) ? null : r.trim();
  } on MissingPluginException {
    if (!context.mounted) return null;
    return _listenInApp(context);
  } on PlatformException catch (e) {
    if (!context.mounted) return null;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${e.message ?? 'Voice typing is not available'}. Using the in-app listener instead.'),
    ));
    return _listenInApp(context);
  }
}

Future<String?> _listenInApp(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    builder: (_) => const _ListenSheet(),
  );
}

class _ListenSheet extends StatefulWidget {
  const _ListenSheet();

  @override
  State<_ListenSheet> createState() => _ListenSheetState();
}

class _ListenSheetState extends State<_ListenSheet> {
  final Dictation dict = Dictation();

  @override
  void initState() {
    super.initState();
    dict.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => dict.start(app.settings.speechLocale));
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    dict.removeListener(_changed);
    dict.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    await dict.stop();
    if (!mounted) return;
    final t = dict.text.trim();
    Navigator.pop(context, t.isEmpty ? null : t);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(dict.active ? 'Listening… keep talking' : 'Stopped',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 80),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(dict.text.isEmpty ? '…' : dict.text, style: const TextStyle(fontSize: 15.5, height: 1.35)),
          ),
          if (dict.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(dict.error!, style: const TextStyle(color: Color(0xFFEF6B6B), fontSize: 12.5)),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              const Spacer(),
              FilledButton.icon(
                icon: const Icon(Icons.check),
                label: const Text('Done'),
                onPressed: _done,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
