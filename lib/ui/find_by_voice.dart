import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/quran.dart';
import '../recitation/engine.dart';
import 'reader.dart';
import 'theme.dart';

/// Istalgan joydan oʻqing: model oyatni butun Qurʼondan topib, mushafni oʻsha yerda ochadi.
Future<void> findByVoice(BuildContext context) async {
  await Services.read(context).player.stop();
  if (!context.mounted) return;
  final found = await showModalBottomSheet<AyahRef>(context: context, builder: (_) => const _Finder());
  if (found != null && context.mounted) openReader(context, found);
}

class _Finder extends StatefulWidget {
  const _Finder();
  @override
  State<_Finder> createState() => _FinderState();
}

class _FinderState extends State<_Finder> {
  String _status = 'Ovoz modeli tayyorlanmoqda…';
  double? _progress;
  bool _failed = false;
  EngineSession? _session;
  StreamSubscription<EngineEvent>? _sub;

  @override
  void initState() {
    super.initState();
    unawaited(_run(Services.read(context).engine));
  }

  Future<void> _run(RecitationEngine engine) async {
    try {
      await engine.prepare((f) => mounted ? setState(() => _progress = f) : null);
      if (!mounted) return;
      final s = await engine.start();
      if (!mounted) return unawaited(s.dispose());
      _session = s;
      _sub = s.events.listen((e) {
        if (e is Heard && mounted) {
          unawaited(_sub?.cancel());
          Navigator.pop(context, (surah: e.start.surah, ayah: e.start.ayah));
        }
      }, onError: _fail);
      await s.listen();
      if (mounted) setState(() => _status = 'Tinglayapman. Istalgan oyatni oʻqing.');
    } catch (e) {
      _fail(e);
    }
  }

  void _fail(Object e) {
    if (mounted) {
      setState(() {
        _failed = true;
        _status = '$e';
      });
    }
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    unawaited(_session?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 48),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(_failed ? Icons.error_outline : Icons.mic, size: 44, color: _failed ? context.colors.error : context.colors.primary),
          const SizedBox(height: 16),
          Text(_status, textAlign: TextAlign.center, style: context.type.titleMedium),
          const SizedBox(height: 16),
          if (!_failed) LinearProgressIndicator(value: _session == null ? _progress : null),
        ]),
      );
}
