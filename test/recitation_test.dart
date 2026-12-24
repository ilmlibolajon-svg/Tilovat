import 'package:flutter_test/flutter_test.dart';
import 'package:tilovat/recitation/controller.dart';
import 'package:tilovat/recitation/engine.dart';

import 'data_test.dart' show loadQuran;
import 'fake_engine.dart';

void main() {
  final ikhlas = loadQuran().surah(112); // 4+2+4+5 = 15 soʻz
  late FakeEngine engine;
  late RecitationController c;

  Future<void> begin({bool hidden = true}) async {
    engine = FakeEngine();
    c = RecitationController(engine, ikhlas, from: 1, to: 4, hidden: hidden);
    await c.start();
    expect(c.phase, Phase.listening);
  }

  test('soʻzlar oʻqilgan sari ochiladi', () async {
    await begin();
    expect(engine.passage, (surah: 112, from: 1, to: 4));
    expect(c.visible(1, 1), isFalse);
    engine.session.hear(112, 1, 2, from: (1, 1));
    expect([c.visible(1, 1), c.visible(1, 2), c.visible(1, 3)], [true, true, false]);
    expect(c.markOf(1, 1), WordMark.read);
    expect(c.markOf(1, 2), WordMark.current);
    engine.session.hear(112, 2, 1, from: (1, 1));
    expect(c.markOf(1, 4), WordMark.read);
    c.dispose();
  });

  test('oʻtkazib yuborilgan oyat oʻqilgan hisoblanmaydi', () async {
    await begin();
    engine.session.hear(112, 1, 4, from: (1, 1));
    engine.session.hear(112, 4, 1, from: (4, 1));
    expect(c.markOf(2, 1), WordMark.unread);
    expect(c.markOf(3, 2), WordMark.unread);
    expect(c.markOf(4, 1), WordMark.current);
    c.dispose();
  });

  test('bir yoʻla kelgan uzun, uzluksiz qamrov toʻliq oʻqilgan hisoblanadi', () async {
    await begin();
    engine.session
      ..hear(112, 3, 4, from: (1, 1))
      ..hear(112, 4, 5, from: (4, 1));
    expect(c.readWords, 15);
    c.dispose();
  });

  // Tilawa 2.5.1 lite modelining haqiqiy chiqishi: Yosin 1–5, 3-oyati kesib tashlangan yozuv.
  test('haqiqiy yozuv: qisqa oyat tashlab ketilsa, oʻqilgan boʻlib koʻrinmaydi', () async {
    final e = FakeEngine();
    final r = RecitationController(e, loadQuran().surah(36), from: 1, to: 5, hidden: true);
    await r.start();
    final skip = MistakeEvent('s', MistakeKind.skipped, (surah: 36, ayah: 3, word: 1));
    e.session
      ..hear(36, 1, 1)
      ..hear(36, 2, 2, from: (1, 1))
      ..hear(36, 3, 1, from: (1, 1))
      ..hear(36, 4, 2, from: (4, 1))
      ..out.add(skip)
      ..hear(36, 5, 3, from: (4, 1))
      ..finals = [skip];
    await r.stop();
    expect([for (var w = 1; w <= 3; w++) r.markOf(3, w)], [WordMark.mistake, WordMark.unread, WordMark.unread]);
    expect(r.markOf(4, 1), WordMark.read);
    expect(r.readAyahs, 4);
    r.dispose();
  });

  test('boʻlakdan tashqaridagi soʻz va xatolar eʼtiborsiz qoladi', () async {
    await begin();
    engine.session
      ..hear(112, 1, 99)
      ..hear(113, 1, 1)
      ..out.add(MistakeEvent('z', MistakeKind.wrong, (surah: 113, ayah: 1, word: 1)));
    expect((c.readWords, c.mistakes.length, c.phase), (0, 0, Phase.listening));
    c.dispose();
  });

  test('tuzatilgan xato belgisi olib tashlanadi, yakuniy roʻyxat modeldan olinadi', () async {
    await begin();
    const at = (surah: 112, ayah: 1, word: 3);
    engine.session.out.add(MistakeEvent('a', MistakeKind.wrong, at));
    expect(c.markOf(1, 3), WordMark.mistake);
    engine.session.out.add(MistakeEvent('a', MistakeKind.wrong, at, active: false));
    expect(c.mistakes, isEmpty);
    engine.session.finals = [MistakeEvent('b', MistakeKind.omitted, (surah: 112, ayah: 4, word: 5))];
    await c.stop();
    expect(c.phase, Phase.done);
    expect(c.mistakes.single.id, 'b');
    expect(engine.session.disposed, isTrue);
    c.dispose();
  });

  test('oxirgi soʻzdan keyin oʻzi toʻxtaydi', () async {
    await begin(hidden: false);
    engine.session
      ..hear(112, 2, 2, from: (1, 1))
      ..hear(112, 3, 4, from: (2, 3 - 1))
      ..hear(112, 4, 5, from: (4, 1));
    await Future<void>.delayed(const Duration(milliseconds: 2200));
    expect(c.phase, Phase.done);
    c.dispose();
  });

  test('ochib koʻrish keyingi yashirin soʻzdan boshlanadi', () async {
    await begin();
    engine.session.hear(112, 1, 1);
    c.peek();
    expect([c.visible(1, 2), c.visible(1, 3)], [true, false]);
    expect(c.peeks, 1);
    c.dispose();
  });

  test('xato tushunarli xabar kalitiga aylanadi', () async {
    engine = FakeEngine()..prepareError = EngineError(EngineFault.microphoneDenied);
    c = RecitationController(engine, ikhlas, from: 1, to: 4, hidden: false);
    await c.start();
    expect((c.phase, c.error), (Phase.failed, 'micDenied'));
    c.dispose();
  });
}
