import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/content.dart';
import '../data/quran.dart';

/// Mushaf siyohlari: lojuvard matn, qizil belgi, zangori-yashil toʻgʻri oʻqilgan soʻz, zarhal oyat raqami.
@immutable
class Inks extends ThemeExtension<Inks> {
  const Inks({required this.text, required this.faint, required this.correct, required this.mistake, required this.gold});
  final Color text, faint, correct, mistake, gold;

  static const light = Inks(
    text: Color(0xFF14284B),
    faint: Color(0x2614284B),
    correct: Color(0xFF1D7A62),
    mistake: Color(0xFFC03524),
    gold: Color(0xFF93681A),
  );
  static const dark = Inks(
    text: Color(0xFFE6EAF4),
    faint: Color(0x30E6EAF4),
    correct: Color(0xFF6CCDB0),
    mistake: Color(0xFFFF8A78),
    gold: Color(0xFFDDB564),
  );

  @override
  Inks copyWith() => this;
  @override
  Inks lerp(Inks? other, double t) => t < .5 || other == null ? this : other;
}

extension InksOf on BuildContext {
  Strings get t => Services.of(this).store.t;
  String surahName(Surah s) => s.nameIn(t.code);
  Inks get inks => Theme.of(this).extension<Inks>()!;
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get type => Theme.of(this).textTheme;
}

TextStyle quranStyle(double size, Color color) =>
    TextStyle(fontFamily: 'AmiriQuran', fontSize: size, height: 2.1, color: color);

ThemeData buildTheme(Brightness b) {
  final light = b == Brightness.light;
  final inks = light ? Inks.light : Inks.dark;
  final ground = light ? const Color(0xFFF3F5F9) : const Color(0xFF0D1424);
  final sheet = light ? Colors.white : const Color(0xFF162038);
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF24478F), brightness: b).copyWith(
    primary: light ? const Color(0xFF24478F) : const Color(0xFFA9C1FF),
    onPrimary: light ? Colors.white : const Color(0xFF0D1F47),
    surface: ground,
    onSurface: inks.text,
    onSurfaceVariant: light ? const Color(0xFF55637F) : const Color(0xFFA5B0C8),
    surfaceContainer: sheet,
    surfaceContainerLow: sheet,
    surfaceContainerHigh: sheet,
    outlineVariant: light ? const Color(0xFFD9DFEA) : const Color(0xFF2A3654),
    error: inks.mistake,
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: 'Onest', extensions: [inks]);
  return base.copyWith(
    scaffoldBackgroundColor: ground,
    textTheme: base.textTheme.copyWith(
      headlineSmall: base.textTheme.headlineSmall!.copyWith(fontWeight: FontWeight.w600, letterSpacing: -.3),
      titleLarge: base.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w600, letterSpacing: -.2),
      titleMedium: base.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(backgroundColor: ground, scrolledUnderElevation: 0, centerTitle: false),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: sheet, elevation: 0, height: 68),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: sheet, showDragHandle: true),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

/// Bitta sirt uslubi: oq varaq, ingichka chegara.
class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: context.colors.surfaceContainer,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: context.colors.outlineVariant),
        ),
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 28, 4, 10),
        child: Semantics(header: true, child: Text(text, style: context.type.titleMedium)),
      );
}
