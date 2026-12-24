import 'package:material_ui/material_ui.dart';

import 'audio/player.dart';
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
  const Services({super.key, required this.quran, required AppStore store, required this.engine, required this.player, required super.child})
      : super(notifier: store);

  final Quran quran;
  final RecitationEngine engine;
  final AyahPlayer player;
  AppStore get store => notifier!;

  static Services of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Services>()!;
  static Services read(BuildContext c) => c.getInheritedWidgetOfExactType<Services>()!;
}

class TilovatApp extends StatelessWidget {
  const TilovatApp({super.key, required this.quran, required this.store, required this.engine, required this.player});

  final Quran quran;
  final AppStore store;
  final RecitationEngine engine;
  final AyahPlayer player;

  @override
  Widget build(BuildContext context) => Services(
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
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(index: _tab, children: const [HomeScreen(), MushafScreen(), WritingScreen(), ResultsScreen()]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Bugun'),
            NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Mushaf'),
            NavigationDestination(icon: Icon(Icons.draw_outlined), selectedIcon: Icon(Icons.draw), label: 'Yozish'),
            NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Natijalar'),
          ],
        ),
      );
}
