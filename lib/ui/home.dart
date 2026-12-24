import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/quran.dart';
import 'reader.dart';
import 'settings.dart';
import 'theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Services.of(context), t = context.t;
    final store = s.store, quran = s.quran;
    final last = quran.refOf(store.lastRead);
    final due = store.duePortions;
    final weak = store.weakAyahs(limit: 3);
    final left = store.dailyGoal - store.today.ayahs;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(children: [
          Expanded(child: Text(t('today'), style: context.type.headlineSmall)),
          IconButton(
            tooltip: t('settings'),
            icon: const Icon(Icons.tune),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
          ),
        ]),
        const SizedBox(height: 8),
        Semantics(
          label: '${t('dailyGoal')}: ${store.today.ayahs} / ${store.dailyGoal}',
          excludeSemantics: true,
          child: SizedBox(height: 210, child: InkWord('ٱقْرَأْ', progress: store.goalProgress)),
        ),
        Text(
          left > 0 ? t('ayahsN', '${store.today.ayahs} / ${store.dailyGoal}') : t('goalDone'),
          textAlign: TextAlign.center,
          style: context.type.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          switch (store.streak) {
            0 => left > 0 ? t('remaining', left) : '',
            final n => t('streak', n),
          },
          textAlign: TextAlign.center,
          style: context.type.bodyMedium!.copyWith(color: context.colors.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          onPressed: () => openReader(context, last),
          icon: const Icon(Icons.menu_book),
          label: Text('${t('continueReading')}: ${context.surahName(quran.surah(last.surah))} ${last.ayah}'),
        ),
        if (due.isNotEmpty) ...[
          SectionTitle(t('reviewDue')),
          for (final p in due.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Sheet(
                onTap: () => openReader(context, (surah: p.surah, ayah: p.from), memorizeTo: p.to),
                child: Row(children: [
                  Expanded(
                    child: Text('${context.surahName(quran.surah(p.surah))} ${p.from}–${p.to}', style: context.type.titleMedium),
                  ),
                  Text(t('fromMemory'), style: TextStyle(color: context.colors.primary, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
        ],
        if (weak.isNotEmpty) ...[
          SectionTitle(t('weak')),
          for (final w in weak) WeakAyahTile(w.$1, w.$2, w.$3),
        ],
      ],
    );
  }
}

/// Xato qilingan soʻzlari qizil siyohda ajratilgan oyat.
class WeakAyahTile extends StatelessWidget {
  const WeakAyahTile(this.ayah, this.count, this.words, {super.key});
  final AyahRef ayah;
  final int count;
  final Set<int> words;

  @override
  Widget build(BuildContext context) {
    final surah = Services.of(context).quran.surah(ayah.surah);
    final all = surah.ayahs[ayah.ayah - 1];
    // Uzun oyatda birinchi xato atrofidagi soʻzlar yetarli.
    final first = words.reduce((a, b) => a < b ? a : b) - 1;
    final from = (first - 3).clamp(0, all.length), to = (first + 6).clamp(0, all.length);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Sheet(
        onTap: () => openReader(context, ayah),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text.rich(
            TextSpan(children: [
              if (from > 0) const TextSpan(text: '… '),
              for (var i = from; i < to; i++)
                TextSpan(
                  text: '${all[i]} ',
                  style: words.contains(i + 1) ? TextStyle(color: context.inks.mistake) : null,
                ),
              if (to < all.length) const TextSpan(text: '…'),
            ]),
            textDirection: TextDirection.rtl,
            style: quranStyle(24, context.inks.text),
          ),
          Text(
            '${context.surahName(surah)} ${ayah.ayah} · ${context.t('mistakesN', count)}',
            style: context.type.bodySmall!.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ]),
      ),
    );
  }
}

/// Xira soʻz: maqsad bajarilgan sari oʻngdan chapga siyohga toʻladi.
class InkWord extends StatelessWidget {
  const InkWord(this.text, {super.key, required this.progress});
  final String text;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? progress : 0, end: progress),
      duration: still ? Duration.zero : const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [context.inks.text, context.inks.text, context.inks.faint, context.inks.faint],
          stops: [0, v, v == 0 ? 0 : (v + .04).clamp(0, 1), 1],
        ).createShader(r),
        child: FittedBox(
          child: Text(text, textDirection: TextDirection.rtl, style: quranStyle(130, Colors.white).copyWith(height: 1.75)),
        ),
      ),
    );
  }
}
