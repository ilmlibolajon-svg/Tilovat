import 'dart:async';

import 'package:tilovat/recitation/engine.dart';

class FakeEngine implements RecitationEngine {
  final session = FakeSession();
  Object? prepareError;
  ({int surah, int from, int to})? passage;
  @override
  bool get ready => true;
  @override
  Future<void> prepare(void Function(double) onProgress) async {
    if (prepareError case final e?) throw e;
  }

  @override
  Future<EngineSession> start({({int surah, int from, int to})? passage, bool pronunciation = false}) async {
    this.passage = passage;
    return session;
  }
}

class FakeSession implements EngineSession {
  final out = StreamController<EngineEvent>.broadcast(sync: true);
  List<MistakeEvent> finals = [];
  bool disposed = false;
  @override
  Stream<EngineEvent> get events => out.stream;
  @override
  Future<void> listen() async {}
  @override
  Future<List<MistakeEvent>> stop() async => finals;
  @override
  Future<void> dispose() async => disposed = true;

  void hear(int s, int a, int w, {(int, int)? from}) =>
      out.add(Heard((surah: s, ayah: from?.$1 ?? a, word: from?.$2 ?? w), (surah: s, ayah: a, word: w)));
}
