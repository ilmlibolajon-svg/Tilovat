import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tilovat/app.dart';
import 'package:tilovat/audio/player.dart';
import 'package:tilovat/data/store.dart';
import 'package:tilovat/recitation/engine.dart';

import 'data_test.dart' show loadQuran;
import 'fake_engine.dart';

void main() {
  final quran = loadQuran();

  testWidgets('Ixlosni yoddan oʻqish: boshidan natijagacha', (t) async {
    t.view.physicalSize = const Size(1080, 2280);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = AppStore(await SharedPreferences.getInstance());
    final engine = FakeEngine();
    await t.pumpWidget(TilovatApp(quran: quran, store: store, engine: engine, player: AyahPlayer()));
    await t.pumpAndSettle();
    expect(find.text('0 / 10 oyat oʻqildi'), findsOneWidget);

    await t.tap(find.text('Mushaf'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'ixlos');
    await t.pumpAndSettle();
    await t.tap(find.text('Ixlos'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Yodlash'));
    await t.pumpAndSettle();
    await t.tap(find.text('1–4-oyatlarni yodlash'));
    await t.pumpAndSettle();
    expect(find.textContaining('Tinglayapman, oʻqing'), findsOneWidget);

    engine.session
      ..hear(112, 2, 2, from: (1, 1))
      ..hear(112, 3, 4, from: (3, 1))
      ..hear(112, 4, 5, from: (4, 1))
      ..finals = [MistakeEvent('x', MistakeKind.wrong, (surah: 112, ayah: 4, word: 4))];
    await t.pump();
    await t.tap(find.text('Tugatish'));
    await t.pumpAndSettle();
    expect(find.text('1 ta xato topildi'), findsOneWidget);
    expect(find.text('Boshqa soʻz oʻqildi'), findsOneWidget);
    expect(store.today.ayahs, 4);
    expect(store.portions.single.surah, 112);
    expect(store.wordMistakes, {'112:4:4': 1});
    expect(t.takeException(), isNull);
  });
}
