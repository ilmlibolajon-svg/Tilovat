import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../audio/player.dart';
import 'theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Services.of(context).store;
    return Scaffold(
      appBar: AppBar(title: const Text('Sozlamalar')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
        const SectionTitle('Kunlik maqsad'),
        Row(children: [
          Expanded(
            child: Slider(
              min: 5,
              max: 100,
              divisions: 19,
              value: store.dailyGoal.toDouble().clamp(5, 100),
              label: '${store.dailyGoal} oyat',
              onChanged: (v) => store.change(() => store.dailyGoal = v.round()),
            ),
          ),
          SizedBox(width: 76, child: Text('${store.dailyGoal} oyat', textAlign: TextAlign.end)),
        ]),
        const SectionTitle('Mushaf'),
        Text('بِسْمِ ٱللَّهِ', textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: quranStyle(store.fontSize, context.inks.text)),
        Slider(
          min: 22,
          max: 48,
          value: store.fontSize,
          semanticFormatterCallback: (v) => 'Harf oʻlchami ${v.round()}',
          onChanged: (v) => store.change(() => store.fontSize = v),
        ),
        SwitchListTile(
          title: const Text('Tarjimani koʻrsatish'),
          value: store.showTranslation,
          onChanged: (v) => store.change(() => store.showTranslation = v),
        ),
        SwitchListTile(
          title: const Text('Tarjima lotin yozuvida'),
          subtitle: const Text('Oʻchirilsa, asl kirill matni koʻrinadi'),
          value: store.latin,
          onChanged: (v) => store.change(() => store.latin = v),
        ),
        const SectionTitle('Tilovatni tekshirish'),
        SwitchListTile(
          title: const Text('Talaffuz va tajvidni ham tekshirish'),
          subtitle: const Text('Harakat, tashdid, madd, gʻunna. Yordamchi vosita, ustoz oʻrnini bosmaydi.'),
          value: store.pronunciation,
          onChanged: (v) => store.change(() => store.pronunciation = v),
        ),
        const SectionTitle('Qori'),
        RadioGroup<int>(
          groupValue: store.reciter,
          onChanged: (v) => store.change(() => store.reciter = v!),
          child: Column(children: [
            for (final (i, r) in reciters.indexed) RadioListTile(value: i, title: Text(r.name)),
          ]),
        ),
        const SectionTitle('Har bir oyatni takrorlash'),
        SegmentedButton(
          showSelectedIcon: false,
          segments: [for (final n in const [1, 3, 5, 10]) ButtonSegment(value: n, label: Text('$n×'))],
          selected: {store.repeat},
          onSelectionChanged: (v) => store.change(() => store.repeat = v.first),
        ),
        const SectionTitle('Koʻrinish'),
        SegmentedButton(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 0, label: Text('Tizim')),
            ButtonSegment(value: 1, label: Text('Yorugʻ')),
            ButtonSegment(value: 2, label: Text('Tungi')),
          ],
          selected: {store.theme},
          onSelectionChanged: (v) => store.change(() => store.theme = v.first),
        ),
        const SectionTitle('Manbalar'),
        Text(
          'Qurʼon matni: Tanzil (Usmoniy, Hafs rivoyati). Tarjima: Alouddin Mansur, QuranEnc.com. '
          'Tilovat yozuvlari: EveryAyah.com. Ovoz modeli: Tilawa. Ovozingiz qurilmada qoladi.',
          style: context.type.bodySmall!.copyWith(color: context.colors.onSurfaceVariant),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(onPressed: () => showLicensePage(context: context), child: const Text('Litsenziyalar')),
        ),
      ]),
    );
  }
}
