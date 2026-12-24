import 'package:tilawa_sdk/tilawa_sdk.dart' as t;

/// Soʻz manzili, 1 dan boshlab.
typedef WordAt = ({int surah, int ayah, int word});

sealed class EngineEvent {}

class Heard extends EngineEvent {
  Heard(this.start, this.end);
  final WordAt start, end;
}

enum MistakeKind { wrong, omitted, added, skipped, pronunciation }

class MistakeEvent extends EngineEvent {
  MistakeEvent(this.id, this.kind, this.at, {this.active = true, this.detail});
  final String id;
  final MistakeKind kind;
  final WordAt at;

  /// `false`: oʻquvchi oʻzini tuzatdi yoki model ishonchi yetmadi, belgini olib tashlash kerak.
  final bool active;

  /// Talaffuz xatosining turi.
  final String? detail;
}

class EngineError implements Exception {
  EngineError(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract class EngineSession {
  Stream<EngineEvent> get events;
  Future<void> listen();

  /// Mikrofonni toʻxtatadi va yakuniy xatolar roʻyxatini qaytaradi.
  Future<List<MistakeEvent>> stop();
  Future<void> dispose();
}

abstract class RecitationEngine {
  bool get ready;
  Future<void> prepare(void Function(double fraction) onProgress);

  /// [passage] boʻlmasa, model oʻqilayotgan joyni butun Qurʼondan oʻzi topadi.
  Future<EngineSession> start({({int surah, int from, int to})? passage, bool pronunciation = false});
}

/// Qurilmaning oʻzida ishlaydigan tilawa modeli. Ovoz qurilmadan chiqmaydi.
class TilawaEngine implements RecitationEngine {
  t.Tilawa? _tilawa;
  Future<void>? _loading;
  final _listeners = <void Function(double)>[];

  @override
  bool get ready => _tilawa != null;

  @override
  Future<void> prepare(void Function(double) onProgress) async {
    if (ready) return;
    _listeners.add(onProgress);
    try {
      await (_loading ??= _load());
    } finally {
      _listeners.remove(onProgress);
      if (!ready) _loading = null;
    }
  }

  Future<void> _load() async {
    // Model 25 MB, maʼlumotnoma 8,5 MB: faqat birinchi marta yuklanadi.
    const share = {'model': (0.0, 0.75), 'reference': (0.75, 0.25)};
    final done = <String, double>{};
    try {
      _tilawa = await t.Tilawa.create(t.TilawaOptions(
        telemetry: false,
        onProgress: (p) {
          if (!share.containsKey(p.stage)) return;
          done[p.stage] = p.fraction.clamp(0, 1).toDouble();
          final sum = [for (final e in done.entries) e.value * share[e.key]!.$2].fold(0.0, (a, b) => a + b);
          for (final l in [..._listeners]) {
            l(sum);
          }
        },
      ));
    } on t.TilawaException catch (e) {
      throw _translate(e);
    }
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

EngineError _translate(t.TilawaException e) => EngineError(switch ((e.name, e.detail)) {
      ('MicrophoneError', 'denied') => 'Mikrofonga ruxsat berilmagan. Telefon sozlamalaridan ruxsat bering.',
      ('MicrophoneError', _) => 'Mikrofonni ochib boʻlmadi. Uni boshqa ilova ishlatayotgan boʻlishi mumkin.',
      ('TilawaLoadError' || 'DownloadError', _) =>
        'Ovoz modelini yuklab boʻlmadi. Internetni tekshirib, qayta urinib koʻring.',
      _ => 'Tilovatni kuzatishda xatolik: ${e.message}',
    });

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
    return MistakeEvent(c.id, kind, c.location,
        active: active, detail: kind == MistakeKind.pronunciation ? _pronunciation(c.errorClass) : null);
  }

  static String _pronunciation(String c) => switch (c) {
        'short_vowel' => 'harakat',
        'missing_shadda' => 'tashdid',
        'madd_natural' => 'madd (choʻzish)',
        'tafkheem' => 'yoʻgʻon-ingichka',
        'ghunna' => 'gʻunna',
        'qalqalah' => 'qalqala',
        _ => 'harf talaffuzi',
      };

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
