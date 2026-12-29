import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tilovat/app.dart';
import 'package:tilovat/audio/player.dart';
import 'package:tilovat/data/content.dart';
import 'package:tilovat/data/store.dart';
import 'package:tilovat/recitation/engine.dart';
import 'package:tilovat/ui/reader.dart';
import 'package:tilovat/ui/settings.dart';

import 'data_test.dart' show loadQuran;
import 'fake_engine.dart';

void main() {
  final quran = loadQuran();
  late AppStore store;
  late FakeEngine engine;

  // Haqiqiy shrift: sinov shriftining enli harflari joylashuvni notoʻgʻri koʻrsatadi.
  setUpAll(() async {
    for (final (family, file) in [('Onest', 'Onest.ttf'), ('AmiriQuran', 'AmiriQuran.ttf')]) {
      final bytes = File('assets/fonts/$file').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  Future<Content> open(WidgetTester t, String language, {Size size = const Size(360, 720), double textScale = 1}) async {
    t.view.physicalSize = size * 3;
    t.view.devicePixelRatio = 3;
    t.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    SharedPreferences.setMockInitialValues({});
    store = AppStore(await SharedPreferences.getInstance());
    engine = FakeEngine();
    late Content content;
    await t.runAsync(() async {
      content = await Content.load();
      await content.apply(store, [Content.localeOf(language)]);
    });
    await t.pumpWidget(TilovatApp(content: content, quran: quran, store: store, engine: engine, player: AyahPlayer()));
    await t.pumpAndSettle();
    return content;
  }

  testWidgets('Ixlosni yoddan oʻqish: boshidan natijagacha', (t) async {
    await open(t, 'uz');
    expect(find.text('Oyatlar: 0 / 10'), findsOneWidget);
    await t.tap(find.text('Mushaf'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'ixlos');
    await t.pumpAndSettle();
    await t.tap(find.text('Ixlos'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Yodlash'));
    await t.pumpAndSettle();
    await t.tap(find.text('Yodlash: 1–4'));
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
    expect(find.text('Xatolar: 1'), findsOneWidget);
    expect(find.text('Boshqa soʻz oʻqildi'), findsOneWidget);
    expect(store.today.ayahs, 4);
    expect(store.portions.single.surah, 112);
    expect(store.wordMistakes, {'112:4:4': 1});
  });

  testWidgets('nomaʼlum telefon tili inglizchaga, arabcha tarjimasiz ochiladi', (t) async {
    await open(t, 'xx');
    expect((store.t.code, store.shownTranslation), ('en', 'en'));
    await open(t, 'uz');
    expect(store.shownTranslation, 'uz-sodiq');
    await open(t, 'ar');
    expect((store.t.code, store.translation), ('ar', null));
    expect(Directionality.of(t.element(find.byType(Shell))), TextDirection.rtl);
  });

  testWidgets('Muhammad Sodiq tarjimasi: matn koʻrinadi, izoh bosilganda ochiladi, lotinda ham', (t) async {
    final content = await open(t, 'uz');
    await t.runAsync(() async {
      store.translationCode = 'uz-sodiq';
      await content.apply(store, const [Locale('uz')]);
    });
    openReader(t.element(find.byType(Shell)), (surah: 112, ayah: 1));
    await t.pumpAndSettle();
    store.change(() => store.latinChoice = false);
    await t.pumpAndSettle();
    expect(find.text('Аллоҳ — Сомаддир.'), findsOneWidget);
    expect(find.textContaining('Ҳожатларни'), findsNothing);
    await t.tap(find.byIcon(Icons.notes).first);
    await t.pumpAndSettle();
    expect(find.textContaining('Ҳожатларни'), findsOneWidget);
    store.change(() => store.latinChoice = true);
    await t.pumpAndSettle();
    expect(find.text('Alloh — Somaddir.'), findsOneWidget);
    expect(find.textContaining('Hojatlarni'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('oʻzbekcha kirill: matnlar, sura nomi va tarjima bir alifboda, lotinga oʻtsa hammasi oʻtadi', (t) async {
    final content = await open(t, 'uz-Cyrl');
    expect((store.t.code, store.shownTranslation), ('uz-Cyrl', 'uz-sodiq'));
    expect(find.textContaining('Фотиҳа'), findsOneWidget);
    expect(store.translationOf((surah: 112, ayah: 2)), 'Аллоҳ — Сомаддир.');
    await t.runAsync(() async {
      store.language = 'uz';
      await content.apply(store, const []);
    });
    await t.pumpAndSettle();
    expect(find.textContaining('Fotiha'), findsOneWidget);
    expect(store.translationOf((surah: 112, ayah: 2)), 'Alloh — Somaddir.');
  });

  // Har bir til kichik ekranda va kattalashtirilgan yozuvda ham sigʻishi kerak.
  for (final code in Directory('assets/i18n').listSync().map((f) => f.uri.pathSegments.last.split('.').first).where((c) => c != 'index').toList()..sort()) {
    testWidgets('ekranlar sigʻadi: $code', (t) async {
      await open(t, code, size: const Size(340, 640), textScale: 1.2);
      expect(store.t.code, code);
      for (var i = 1; i < 4; i++) {
        await t.tap(find.byType(NavigationDestination).at(i));
        await t.pumpAndSettle();
      }
      final context = t.element(find.byType(Shell));
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
      await t.pumpAndSettle();
      await t.drag(find.byType(ListView).last, const Offset(0, -900));
      await t.pumpAndSettle();
      Navigator.pop(context);
      await t.pumpAndSettle();
      openReader(context, (surah: 112, ayah: 1), memorizeTo: 4);
      await t.pumpAndSettle();
      engine.session.hear(112, 1, 3, from: (1, 1));
      await t.pumpAndSettle();
      await t.tap(find.text(store.t('finish')));
      await t.pumpAndSettle();
      expect(find.text(store.t('again')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}

