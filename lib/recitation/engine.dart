import 'package:tilawa_sdk/tilawa_sdk.dart' as t;

import 'model_files.dart';

/// Soʻz manzili, 1 dan boshlab.
typedef WordAt = ({int surah, int ayah, int word});

sealed class EngineEvent {}

class Heard extends EngineEvent {
  Heard(this.start, this.end);
  final WordAt start, end;
}

enum MistakeKind { wrong, omitted, added, skipped, pronunciation }

class MistakeEvent extends EngineEvent {
  MistakeEvent(this.id, this.kind, this.at, {this.active = true});
  final String id;
  final MistakeKind kind;
  final WordAt at;

  /// `false`: oʻquvchi oʻzini tuzatdi yoki model ishonchi yetmadi, belgini olib tashlash kerak.
  final bool active;
}

enum EngineFault { microphoneDenied, microphoneBusy, engine }

class EngineError implements Exception {
  EngineError(this.fault, [this.message = '']);
  final EngineFault fault;
  final String message;

  /// Matn kaliti.
  String get key => switch (fault) {
        EngineFault.microphoneDenied => 'micDenied',
        EngineFault.microphoneBusy => 'micBusy',
        EngineFault.engine => 'engineError',
      };

  static String keyOf(Object e) => e is EngineError ? e.key : 'engineError';

  @override
  String toString() => 'EngineError($fault, $message)';
}

abstract class EngineSession {
  Stream<EngineEvent> get events;
  Future<void> listen();

  /// Mikrofonni toʻxtatadi va yakuniy xatolar roʻyxatini qaytaradi.
  Future<List<MistakeEvent>> stop();
  Future<void> dispose();
}

abstract class RecitationEngine {
  Future<void> prepare();

  /// [passage] boʻlmasa, model oʻqilayotgan joyni butun Qurʼondan oʻzi topadi.
  Future<EngineSession> start({({int surah, int from, int to})? passage, bool pronunciation = false});
}

/// Qurilmaning oʻzida ishlaydigan tilawa modeli. Ovoz qurilmadan chiqmaydi.
class TilawaEngine implements RecitationEngine {
  t.Tilawa? _tilawa;
  Future<void>? _loading;

  @override
  Future<void> prepare() async {
    if (_tilawa != null) return;
    try {
      await (_loading ??= _load());
    } finally {
      _loading = null;
    }
  }

  Future<void> _load() async {
    final options = t.TilawaOptions(tier: t.TilawaTier.lite, assetBase: await ModelFiles.base(), telemetry: false);
    try {
      _tilawa = await t.Tilawa.create(options);
    } on t.TilawaException {
      // Birinchi ishga tushirish (yoki tizim keshni tozalagan): fayllarni ilova ichidan chiqarib, qayta ochamiz.
      try {
        await ModelFiles.unpack();
        _tilawa = await t.Tilawa.create(options);
      } on t.TilawaException catch (e) {
        throw _translate(e);
      }
    }
    await ModelFiles.clean();
  }

  @override
  Future<EngineSession> start({({int surah, int from, int to})? passage, bool pronunciation = false}) async {
    final policy = t.SessionPolicy(
      confirm: t.Confirm.nextWord,
      pronunciation: pronunciation ? t.Pronunciation.all : null,
    );
    try {
      return _TilawaSession(await (passage == null
          ? _tilawa!.startFreeRecitation(policy: policy)
          : _tilawa!.startMemorization(
              t.Passage(surah: passage.surah, fromAyah: passage.from, toAyah: passage.to),
              policy: policy,
            )));
    } on t.TilawaException catch (e) {
      throw _translate(e);
    }
  }
}

EngineError _translate(t.TilawaException e) => EngineError(
      switch ((e.name, e.detail)) {
        ('MicrophoneError', 'denied') => EngineFault.microphoneDenied,
        ('MicrophoneError', _) => EngineFault.microphoneBusy,
        _ => EngineFault.engine,
      },
      '$e',
    );

class _TilawaSession implements EngineSession {
  _TilawaSession(this._s);
  final t.TilawaSession _s;
  t.Microphone? _mic;

  @override
  late final Stream<EngineEvent> events = _s.events
      .map(_convert)
      .where((e) => e != null)
      .cast<EngineEvent>()
      .handleError((Object e) => throw _translate(e as t.TilawaException), test: (e) => e is t.TilawaException);

  static EngineEvent? _convert(t.TilawaEvent e) => switch (e) {
        t.PositionEvent(state: 'locked', :final observed) when observed.isNotEmpty =>
          Heard(observed.first.span.start, observed.first.word),
        t.CheckerEvent c when c.state == 'confirmed' || c.due => _mistake(c, true),
        t.CheckerEvent c when c.state != 'suspected' => _mistake(c, false),
        _ => null,
      };

  static MistakeEvent _mistake(t.CheckerEvent c, bool active) {
    final kind = switch (c.errorClass) {
      'wrong_word' => MistakeKind.wrong,
      'omitted_word' => MistakeKind.omitted,
      'added_word' => MistakeKind.added,
      'skipped_passage' => MistakeKind.skipped,
      _ => MistakeKind.pronunciation,
    };
    return MistakeEvent(c.id, kind, c.location, active: active);
  }

  @override
  Future<void> listen() async {
    try {
      _mic = await _s.listen();
    } on t.TilawaException catch (e) {
      throw _translate(e);
    }
  }

  @override
  Future<List<MistakeEvent>> stop() async {
    try {
      await (_mic?.stop() ?? _s.end());
      return [for (final c in await _s.mistakes()) _mistake(c, true)];
    } on t.TilawaException catch (e) {
      throw _translate(e);
    }
  }

  @override
  Future<void> dispose() => _s.dispose();
}
