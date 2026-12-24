import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../data/quran.dart';
import 'audio_files.dart';
import 'reciters.dart';

/// Suradagi oyatlarni ketma-ket, har birini kerakli marta takrorlab eshittiradi.
class AyahPlayer extends ChangeNotifier {
  final _files = AudioFiles();
  AudioPlayer? _player;
  Map<String, dynamic>? _timings;
  int _run = 0;
  AyahRef? current;
  bool playing = false;
  bool loading = false;

  /// Xato matnining kaliti.
  String? error;

  /// Shundan uzun sura fayli oldindan toʻliq yuklanmaydi, oqim bilan eshittiriladi.
  static const _maxDownload = Duration(minutes: 5);

  Future<void> play(Surah surah, int from, {required Reciter reciter, int repeat = 1}) async {
    final run = ++_run;
    final p = _player ??= AudioPlayer();
    error = null;
    playing = loading = true;
    current = (surah: surah.number, ayah: from);
    notifyListeners();
    try {
      await (reciter.timed ? _playTimed : _playFiles)(p, run, surah, from, reciter, repeat);
    } catch (e) {
      if (run != _run) return;
      debugPrint('Audio: $e');
      error = 'audioError';
    }
    if (run == _run) _finish();
  }

  Future<void> _open(AudioPlayer p, String url, {bool download = true}) async {
    if (download && !kIsWeb) {
      await p.setFilePath(await _files.get(url));
      return;
    }
    for (var attempt = 1; ; attempt++) {
      try {
        await p.setUrl(url);
        return;
      } on PlayerException {
        if (attempt == 4) rethrow;
        await Future<void>.delayed(Duration(seconds: attempt * attempt));
      }
    }
  }

  void _at(int surah, int ayah) {
    loading = false;
    current = (surah: surah, ayah: ayah);
    notifyListeners();
  }

  Future<void> _playFiles(AudioPlayer p, int run, Surah surah, int from, Reciter reciter, int repeat) async {
    for (var a = from; a <= surah.ayahs.length; a++) {
      await _open(p, reciter.ayahUrl((surah: surah.number, ayah: a)));
      if (run != _run) return;
      if (a < surah.ayahs.length && !kIsWeb) {
        _files.get(reciter.ayahUrl((surah: surah.number, ayah: a + 1))).ignore();
      }
      _at(surah.number, a);
      for (var i = 0; i < repeat; i++) {
        await p.seek(Duration.zero);
        if (run != _run) return;
        unawaited(p.play());
        await p.processingStateStream.firstWhere((s) => s == ProcessingState.completed || run != _run);
        if (run != _run) return;
        await p.pause();
      }
    }
  }

  Future<void> _playTimed(AudioPlayer p, int run, Surah surah, int from, Reciter reciter, int repeat) async {
    _timings ??= jsonDecode(await rootBundle.loadString('assets/data/timings.json')) as Map<String, dynamic>;
    // Har oyatning boshlanishi va oxirida suraning tugashi, millisekundda.
    final ms = ((_timings![reciter.id] as List)[surah.number - 1] as List).cast<int>();
    await _open(p, reciter.surahUrl(surah.number), download: ms.last <= _maxDownload.inMilliseconds);
    if (run != _run) return;
    await p.seek(Duration(milliseconds: ms[from - 1]));
    if (run != _run) return;
    unawaited(p.play());
    for (var a = from; a <= surah.ayahs.length; a++) {
      _at(surah.number, a);
      final end = Duration(milliseconds: ms[a]);
      for (var i = 0; i < repeat; i++) {
        if (i > 0) await p.seek(Duration(milliseconds: ms[a - 1]));
        await p
            .createPositionStream(minPeriod: const Duration(milliseconds: 50), maxPeriod: const Duration(milliseconds: 100))
            .firstWhere((t) => t >= end || run != _run || p.processingState == ProcessingState.completed);
        if (run != _run) return;
      }
    }
    await p.pause();
  }

  void _finish() {
    playing = loading = false;
    current = null;
    notifyListeners();
  }

  Future<void> stop() async {
    _run++;
    if (playing) _finish();
    await _player?.stop();
  }

  @override
  void dispose() {
    _run++;
    _player?.dispose();
    super.dispose();
  }
}
