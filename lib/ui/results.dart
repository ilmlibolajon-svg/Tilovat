import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/store.dart';
import 'home.dart';
import 'reader.dart';
import 'theme.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Services.of(context);
    final store = s.store;
    final all = store.days.values;
    final ayahs = all.fold(0, (n, d) => n + d.ayahs);
    final words = all.fold(0, (n, d) => n + d.words);
    final mistakes = all.fold(0, (n, d) => n + d.mistakes);
    final memorized = <(int, int)>{
      for (final p in store.portions)
        for (var a = p.from; a <= p.to; a++) (p.surah, a),
    };
    final portions = [...store.portions]..sort((a, b) => a.due.compareTo(b.due));
    final today = dayKey(store.now);
    final weak = store.weakAyahs();
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
      Text('Natijalar', style: context.type.headlineSmall),
      const SizedBox(height: 16),
      Sheet(
        child: Column(children: [
          _row(context, 'Oʻqilgan oyatlar', '$ayahs'),
          _row(context, 'Xatosiz oʻqilgan soʻzlar',
              words == 0 ? '–' : '${(100 * max(0, words - mistakes) / words).toStringAsFixed(1)}%'),
          _row(context, 'Yodlangan oyatlar', '${memorized.length}'),
          _row(context, 'Ketma-ket kunlar', '${store.streak}'),
        ]),
      ),
      const SectionTitle('Oxirgi 14 kun'),
      _Days(store.lastDays(14), store.dailyGoal),
      const SectionTitle('Yodlangan boʻlaklar'),
      if (portions.isEmpty)
        Text(
          'Mushafda oyatni bosib, «Yodlash»ni tanlang. Yoddan oʻqiganingiz shu yerda takrorlash jadvaliga tushadi.',
          style: TextStyle(color: context.colors.onSurfaceVariant),
        ),
      for (final p in portions)
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          onTap: () => openReader(context, (surah: p.surah, ayah: p.from), memorizeTo: p.to),
          title: Text('${s.quran.surah(p.surah).name}, ${p.from}–${p.to}'),
          subtitle: LinearProgressIndicator(value: (p.level + 1) / reviewIntervals.length, semanticsLabel: 'Mustahkamlik'),
          trailing: Text(p.due.compareTo(today) <= 0 ? 'Bugun' : p.due.split('-').reversed.take(2).join('.')),
        ),
      if (weak.isNotEmpty) const SectionTitle('Koʻp xato qilingan oyatlar'),
      for (final w in weak) WeakAyahTile(w.$1, w.$2, w.$3),
    ]);
  }

  Widget _row(BuildContext context, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Expanded(child: Text(label, style: TextStyle(color: context.colors.onSurfaceVariant))),
          Text(value, style: context.type.titleLarge),
        ]),
      );
}

class _Days extends StatelessWidget {
  const _Days(this.days, this.goal);
  final List<(DateTime, DayLog)> days;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final top = days.map((d) => d.$2.ayahs).fold(goal, max) * 1.1;
    const h = 120.0;
    return Sheet(
      child: Column(children: [
        SizedBox(
          height: h,
          child: Stack(children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: h * goal / top,
              child: Container(height: 1, color: context.inks.gold),
            ),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final (date, d) in days)
                Expanded(
                  child: Tooltip(
                    message: '${date.day}.${date.month.toString().padLeft(2, '0')}: ${d.ayahs} oyat, ${d.mistakes} xato',
                    triggerMode: TooltipTriggerMode.tap,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: max(3, h * d.ayahs / top),
                      decoration: BoxDecoration(
                        color: d.ayahs >= goal
                            ? context.colors.primary
                            : d.ayahs > 0
                                ? context.colors.primary.withValues(alpha: .45)
                                : context.colors.outlineVariant,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ),
                  ),
                ),
            ]),
          ]),
        ),
        const SizedBox(height: 6),
        Row(children: [
          for (final (date, _) in days)
            Expanded(
              child: Text('${date.day}', textAlign: TextAlign.center, style: context.type.labelSmall!.copyWith(color: context.colors.onSurfaceVariant)),
            ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Container(width: 16, height: 1, color: context.inks.gold),
          const SizedBox(width: 6),
          Text('Maqsad: $goal oyat', style: context.type.labelMedium!.copyWith(color: context.colors.onSurfaceVariant)),
        ]),
      ]),
    );
  }
}
