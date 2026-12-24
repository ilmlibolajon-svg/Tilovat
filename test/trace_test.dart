import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilovat/writing/trace.dart';

void main() {
  /// «ب» ga oʻxshash shakl: gorizontal tana va ostida nuqta.
  Mask letter() {
    final m = Mask(120, 80);
    for (var x = 20; x <= 100; x++) {
      m.disc(x.toDouble(), 30, 4);
    }
    return m..disc(60, 60, 5);
  }

  const body = [Offset(100, 30), Offset(60, 31), Offset(20, 30)];

  test('toʻliq yozilgan harf oʻtadi', () {
    final r = scoreTrace(letter(), [body, [const Offset(60, 60)]], 9);
    expect(r.passed, isTrue, reason: '${r.coverage} ${r.accuracy}');
  });

  test('nuqtasi qolgan harf oʻtmaydi', () {
    final r = scoreTrace(letter(), [body], 9);
    expect(r.coverage, greaterThan(.8), reason: 'faqat foiz boʻyicha oʻtib ketgan boʻlardi');
    expect((r.missedParts, r.passed), (1, false));
  });

  test('hamma joyni boʻyash oʻtmaydi', () {
    final scribble = [for (var y = 0; y < 80; y += 4) ...[Offset(0, y.toDouble()), Offset(119, y.toDouble())]];
    final r = scoreTrace(letter(), [scribble], 9);
    expect((r.coverage > .9, r.passed), (true, false));
  });

  testWidgets('shriftdagi haqiqiy harf markazga joylashadi, nuqtasi alohida boʻlak', (t) async {
    await t.runAsync(() async {
      final font = FontLoader('AmiriQuran')..addFont(rootBundle.load('assets/fonts/AmiriQuran.ttf'));
      await font.load();
      const area = Size(360, 420);
      final ba = await GlyphLayout.fit('ب', area);
      expect(ba.mask.parts().length, 2);
      final ta = await GlyphLayout.fit('ت', area);
      expect(ta.mask.parts().length, inInclusiveRange(2, 3));
      final word = await GlyphLayout.fit('فَأَسْقَيْنَـٰكُمُوهُ', area);
      final cells = [for (var i = 0; i < word.mask.cells.length; i++) if (word.mask.cells[i] != 0) i];
      final xs = cells.map((i) => i % word.mask.width);
      expect(xs.reduce((a, b) => a < b ? a : b), greaterThan(8));
      expect(xs.reduce((a, b) => a > b ? a : b), lessThan(word.mask.width - 8));
    });
  });
}
