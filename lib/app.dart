import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'audio/player.dart';
import 'data/content.dart';
import 'data/quran.dart';
import 'data/store.dart';
import 'recitation/engine.dart';
import 'ui/home.dart';
import 'ui/mushaf.dart';
import 'ui/results.dart';
import 'ui/theme.dart';
import 'ui/writing.dart';

/// Butun ilova uchun umumiy xizmatlar. `Services.of` saqlangan holat oʻzgarganda qayta chizdiradi.
class Services extends InheritedNotifier<AppStore> {
  const Services({super.key, required this.content, required this.quran, required AppStore store, required this.engine, required this.player, required super.child})
      : super(notifier: store);

  final Content content;
  final Quran quran;
  final RecitationEngine engine;
  final AyahPlayer player;
  AppStore get store => notifier!;

  static Services of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Services>()!;
  static Services read(BuildContext c) => c.getInheritedWidgetOfExactType<Services>()!;
}

class TilovatApp extends StatelessWidget {
  const TilovatApp({super.key, required this.content, required this.quran, required this.store, required this.engine, required this.player});

  final Content content;
  final Quran quran;
  final AppStore store;
  final RecitationEngine engine;
  final AyahPlayer player;

  @override
  Widget build(BuildContext context) => Services(
        content: content,
        quran: quran,
        store: store,
        engine: engine,
        player: player,
        child: Builder(
          builder: (context) => MaterialApp(
            title: 'Tilovat',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            themeMode: const [ThemeMode.system, ThemeMode.light, ThemeMode.dark][Services.of(context).store.theme],
            locale: Content.localeOf(Services.of(context).store.t.code),
            supportedLocales: [for (final c in content.languages.keys) Content.localeOf(c)],
            localizationsDelegates: const [
              _WithFallback<MaterialLocalizations>(GlobalMaterialLocalizations.delegate),
              _WithFallback<CupertinoLocalizations>(GlobalCupertinoLocalizations.delegate),
              GlobalWidgetsLocalizations.delegate,
            ],
            home: const Shell(),
          ),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(index: _tab, children: const [HomeScreen(), MushafScreen(), WritingScreen(), ResultsScreen()]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.today_outlined), selectedIcon: const Icon(Icons.today), label: t('today')),
            NavigationDestination(icon: const Icon(Icons.menu_book_outlined), selectedIcon: const Icon(Icons.menu_book), label: t('mushaf')),
            NavigationDestination(icon: const Icon(Icons.draw_outlined), selectedIcon: const Icon(Icons.draw), label: t('writing')),
            NavigationDestination(icon: const Icon(Icons.insights_outlined), selectedIcon: const Icon(Icons.insights), label: t('results')),
          ],
        ),
      );
  }
}

/// Flutter'ning tayyor matnlari hamma tilda ham yoʻq (masalan, somali, tojik). Unda inglizchasi olinadi.
class _WithFallback<T> extends LocalizationsDelegate<T> {
  const _WithFallback(this._all);
  final LocalizationsDelegate<T> _all;

  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<T> load(Locale locale) => _all.load(_all.isSupported(locale) ? locale : const Locale('en'));
  @override
  bool shouldReload(_WithFallback<T> old) => false;
}
