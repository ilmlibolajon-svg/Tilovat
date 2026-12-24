import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/quran.dart';
import 'engine.dart';

enum Phase { idle, preparing, listening, finishing, done, failed }

enum WordMark { unread, read, current, mistake }

/// Bitta tilovat: ovoz modeli hodisalarini mushafdagi soʻz holatlariga aylantiradi.
class RecitationController extends ChangeNotifier {
  RecitationController(this.engine, this.surah, {required this.from, required this.to, required this.hidden, this.pronunciation = false});

  final RecitationEngine engine;
  final Surah surah;
  final int from, to;

  /// Yodlash rejimi: oʻqilmagan soʻzlar yashirin.
  final bool hidden;
  final bool pronunciation;

  Phase phase = Phase.idle;
  double progress = 0;
  String? error;
  ({int ayah, int word})? cursor;
  final _read = <(int, int)>{};
  final _peeked = <(int, int)>{};
  final _mistakes = <String, MistakeEvent>{};
  EngineSession? _session;
  StreamSubscription<EngineEvent>? _sub;
  Timer? _autoStop;
  bool _disposed = false;

  Iterable<MistakeEvent> get mistakes => _mistakes.values;
  int get peeks => _peeked.length;
  int get totalWords => surah.wordCount(from, to);
  int get readWords => _read.length;
  bool get running => phase == Phase.preparing || phase == Phase.listening || phase == Phase.finishing;

  /// Kamida 80% soʻzi oʻqilgan oyatlar.
  int get readAyahs {
    var n = 0;
    for (var a = from; a <= to; a++) {
      final len = surah.ayahs[a - 1].length;
      final r = [for (var w = 1; w <= len; w++) if (_read.contains((a, w))) w].length;
      if (r >= len * 0.8) n++;
    }
    return n;
  }

  bool get complete => readWords >= totalWords * 0.95;

  WordMark markOf(int ayah, int word) {
    if (_mistakes.values.any((m) => m.at.ayah == ayah && m.at.word == word)) return WordMark.mistake;
    if (cursor?.ayah == ayah && cursor?.word == word && phase == Phase.listening) return WordMark.current;
    return _read.contains((ayah, word)) ? WordMark.read : WordMark.unread;
  }

  bool visible(int ayah, int word) =>
      !hidden ||
      ayah < from ||
      ayah > to ||
      phase == Phase.done ||
      _peeked.contains((ayah, word)) ||
      markOf(ayah, word) != WordMark.unread;

  Future<void> start() async {
    phase = Phase.preparing;
    error = null;
    notifyListeners();
    try {
      await engine.prepare((f) {
        progress = f;
        _notify();
      });
      if (_disposed) return;
      final s = _session = await engine.start(
        passage: (surah: surah.number, from: from, to: to),
        pronunciation: pronunciation,
      );
      if (_disposed) return unawaited(s.dispose());
      _sub = s.events.listen(_on, onError: _fail);
      await s.listen();
      if (_disposed) return;
      phase = Phase.listening;
    } catch (e) {
      _fail(e);
    }
    _notify();
  }

  void _on(EngineEvent e) {
    switch (e) {
      case Heard():
        _heard(e);
      case MistakeEvent():
        _apply(e);
    }
    _notify();
  }

  void _apply(MistakeEvent m) => m.active && _indexOf(m.at) != null ? _mistakes[m.id] = m : _mistakes.remove(m.id);

  void _heard(Heard e) {
    final end = _indexOf(e.end);
    if (end == null) return; // boʻlakdan tashqarida oʻqilmoqda
    // Qamrov uzluksiz oʻqilgan joy: oʻtkazib yuborilgandan keyin model uni yangi joydan boshlaydi.
    final start = _indexOf(e.start) ?? end;
    for (var i = start; i <= end; i++) {
      _read.add(_words[i]);
    }
    cursor = (ayah: e.end.ayah, word: e.end.word);
    _autoStop?.cancel();
    if (end == _words.length - 1) _autoStop = Timer(const Duration(seconds: 2), stop);
  }

  late final _words = [
    for (var a = from; a <= to; a++)
      for (var w = 1; w <= surah.ayahs[a - 1].length; w++) (a, w),
  ];
  late final _at = {for (final (i, w) in _words.indexed) w: i};
  int _index(int ayah, int word) => _at[(ayah, word)]!;
  int? _indexOf(WordAt w) => w.surah == surah.number ? _at[(w.ayah, w.word)] : null;

  /// Yodlashda keyingi yashirin soʻzni ochib koʻrsatadi.
  void peek() {
    final from = cursor == null ? 0 : _index(cursor!.ayah, cursor!.word) + 1;
    for (var i = from; i < _words.length; i++) {
      if (_peeked.add(_words[i])) break;
    }
    notifyListeners();
  }

  Future<void> stop() async {
    if (phase != Phase.listening) return;
    _autoStop?.cancel();
    phase = Phase.finishing;
    _notify();
    try {
      final last = await _session!.stop();
      _mistakes
        ..clear()
        ..addEntries([for (final m in last) if (_indexOf(m.at) != null) MapEntry(m.id, m)]);
      phase = Phase.done;
    } catch (e) {
      _fail(e);
    }
    _notify();
    await _release();
  }

  void _fail(Object e) {
    if (phase == Phase.failed) return;
    _autoStop?.cancel();
    phase = Phase.failed;
    error = e is EngineError ? e.message : 'Kutilmagan xatolik: $e';
    unawaited(_release());
    _notify();
  }

  Future<void> _release() async {
    final s = _session;
    _session = null;
    unawaited(_sub?.cancel());
    _sub = null;
    try {
      await s?.dispose();
    } catch (_) {
      // Seans allaqachon yopilgan.
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _autoStop?.cancel();
    unawaited(_release());
    super.dispose();
  }
}
