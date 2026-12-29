import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../audio/reciters.dart';
import '../data/translit.dart';
import 'theme.dart';

typedef _Option = ({String id, String title, String subtitle});

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _apply(BuildContext context, VoidCallback change) async {
    final s = Services.read(context);
    final system = View.of(context).platformDispatcher.locales;
    s.store.change(change);
    await s.content.apply(s.store, system);
  }

  @override
  Widget build(BuildContext context) {
    final s = Services.of(context), store = s.store, t = context.t;
    final shown = s.content.translations[store.shownTranslation];

    Widget choice(String title, String value, List<_Option> options, String selected, void Function(String) onPick) => ListTile(
          title: Text(title),
          subtitle: Text(value),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            final id = await Navigator.push(
              context,
              MaterialPageRoute<String>(builder: (_) => _PickScreen(title: title, options: options, selected: selected)),
            );
            if (id != null && context.mounted) onPick(id);
          },
        );

    return Scaffold(
      appBar: AppBar(title: Text(t('settings'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
        choice(
          t('language'),
          store.language.isEmpty ? '${t('system')}: ${s.content.languages[t.code]}' : s.content.languages[t.code]!,
          [
            (id: '', title: t('system'), subtitle: ''),
            for (final e in s.content.languages.entries) (id: e.key, title: e.value, subtitle: ''),
          ],
          store.language,
          // Til almashsa, tarjima ham shu tilga oʻtadi.
          (id) => _apply(context, () {
            store.language = id;
            store.translationCode = null;
            store.latinChoice = null;
          }),
        ),
        choice(
          t('translation'),
          shown == null ? '–' : '${shown.name}, ${shown.author}',
          [
            (id: '', title: '–', subtitle: ''),
            for (final e in s.content.translations.entries) (id: e.key, title: e.value.name, subtitle: e.value.author),
          ],
          store.shownTranslation,
          (id) => _apply(context, () => store.translationCode = id),
        ),
        if (store.uzbekTranslation)
          SwitchListTile(
            title: Text(t.code == 'uz-Cyrl' ? 'Таржима лотин ёзувида' : 'Tarjima lotin yozuvida'),
            value: store.latin,
            onChanged: (v) => store.change(() => store.latinChoice = v),
          ),
        choice(
          t('reciter'),
          reciterById(store.reciter).name,
          [for (final r in reciters) (id: r.id, title: r.name, subtitle: '')],
          store.reciter,
          (id) => store.change(() => store.reciter = id),
        ),
        SwitchListTile(
          title: Text(t('tajweed')),
          subtitle: Text(t('tajweedNote')),
          value: store.pronunciation,
          onChanged: (v) => store.change(() => store.pronunciation = v),
        ),
        SectionTitle(t('dailyGoal')),
        Row(children: [
          Expanded(
            child: Slider(
              min: 5,
              max: 100,
              divisions: 19,
              value: store.dailyGoal.toDouble().clamp(5, 100),
              onChanged: (v) => store.change(() => store.dailyGoal = v.round()),
            ),
          ),
          SizedBox(width: 48, child: Text('${store.dailyGoal}', textAlign: TextAlign.end, style: context.type.titleMedium)),
        ]),
        SectionTitle(t('textSize')),
        Text('بِسْمِ ٱللَّهِ', textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: quranStyle(store.fontSize, context.inks.text)),
        Slider(min: 22, max: 48, value: store.fontSize, onChanged: (v) => store.change(() => store.fontSize = v)),
        SectionTitle(t('repeatAyah')),
        SegmentedButton(
          showSelectedIcon: false,
          segments: [for (final n in const [1, 3, 5, 10]) ButtonSegment(value: n, label: Text('$n×'))],
          selected: {store.repeat},
          onSelectionChanged: (v) => store.change(() => store.repeat = v.first),
        ),
        SectionTitle(t('appearance')),
        SegmentedButton(
          showSelectedIcon: false,
          segments: [
            for (final (i, k) in const ['system', 'light', 'dark'].indexed) ButtonSegment(value: i, label: Text(t(k))),
          ],
          selected: {store.theme},
          onSelectionChanged: (v) => store.change(() => store.theme = v.first),
        ),
        SectionTitle(t('sources')),
        Text(
          ['Tanzil', if (shown != null) '${shown.author} (${shown.source})', 'EveryAyah.com', 'MP3Quran.net', 'Tilawa'].join(' · '),
          style: context.type.bodySmall!.copyWith(color: context.colors.onSurfaceVariant),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => showLicensePage(context: context, applicationName: 'Tilovat'),
            child: Text(t.code == 'uz-Cyrl' ? toCyrillic(MaterialLocalizations.of(context).viewLicensesButtonLabel) : MaterialLocalizations.of(context).viewLicensesButtonLabel),
          ),
        ),
      ]),
    );
  }
}

class _PickScreen extends StatefulWidget {
  const _PickScreen({required this.title, required this.options, required this.selected});
  final String title, selected;
  final List<_Option> options;
  @override
  State<_PickScreen> createState() => _PickScreenState();
}

class _PickScreenState extends State<_PickScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final list = [
      for (final o in widget.options)
        if (foldUzbek('${o.title} ${o.subtitle} ${o.id}').contains(_q)) o,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _q = foldUzbek(v.trim())),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), border: OutlineInputBorder(), isDense: true),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: list.length,
            itemBuilder: (context, i) {
              final o = list[i], on = o.id == widget.selected;
              return ListTile(
                selected: on,
                title: Text(o.title),
                subtitle: o.subtitle.isEmpty ? null : Text(o.subtitle),
                trailing: on ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, o.id),
              );
            },
          ),
        ),
      ]),
    );
  }
}
