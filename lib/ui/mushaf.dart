import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/quran.dart';
import '../data/translit.dart';
import 'find_by_voice.dart';
import 'reader.dart';
import 'theme.dart';

class MushafScreen extends StatefulWidget {
  const MushafScreen({super.key});
  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  final _query = TextEditingController();
  int _view = 0;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Services.of(context);
    final q = _query.text.trim();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: TextField(
          controller: _query,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Sura, 2:255 yoki tarjimadan soʻz',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: q.isEmpty
                ? IconButton(
                    tooltip: 'Ovoz bilan topish',
                    icon: const Icon(Icons.mic_none),
                    onPressed: () => findByVoice(context),
                  )
                : IconButton(
                    tooltip: 'Tozalash',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(_query.clear),
                  ),
            filled: true,
            fillColor: context.colors.surfaceContainer,
            contentPadding: EdgeInsets.zero,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.colors.outlineVariant),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      if (q.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('Suralar')),
                ButtonSegment(value: 1, label: Text('Poralar')),
                ButtonSegment(value: 2, label: Text('Xatchoʻp')),
              ],
              selected: {_view},
              onSelectionChanged: (v) => setState(() => _view = v.first),
            ),
          ),
        ),
      Expanded(child: q.isNotEmpty ? _results(s, q) : [_surahs, _juz, _bookmarks][_view](s)),
    ]);
  }

  Widget _surahs(Services s) => ListView.builder(
        key: const PageStorageKey('surahs'),
        itemCount: 114,
        itemBuilder: (_, i) => _SurahTile(s.quran.surahs[i]),
      );

  Widget _juz(Services s) => ListView.builder(
        key: const PageStorageKey('juz'),
        itemCount: 30,
        itemBuilder: (context, i) {
          final id = s.quran.juzStarts[i];
          final r = s.quran.refOf(id);
          return ListTile(
            onTap: () => openReader(context, r),
            title: Text('${i + 1}-pora', style: context.type.titleMedium),
            subtitle: Text('${s.quran.surah(r.surah).name}, ${r.ayah}-oyat · ${s.quran.pageOf(id)}-bet'),
          );
        },
      );

  Widget _bookmarks(Services s) {
    final ids = s.store.bookmarks.toList()..sort();
    if (ids.isEmpty) return const _Empty('Hali xatchoʻp yoʻq. Mushafda oyatni bosib, «Xatchoʻp qoʻyish»ni tanlang.');
    return ListView(children: [for (final id in ids) _AyahTile(s.quran.refOf(id))]);
  }

  Widget _results(Services s, String q) {
    final surahs = s.quran.findSurahs(q), ayahs = s.quran.findAyahs(q);
    if (surahs.isEmpty && ayahs.isEmpty) {
      return const _Empty('Hech narsa topilmadi. Boshqa soʻz yoki «sura:oyat» raqamini yozib koʻring.');
    }
    return ListView(children: [for (final x in surahs) _SurahTile(x), for (final a in ayahs) _AyahTile(a)]);
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(40),
        child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: context.colors.onSurfaceVariant)),
      );
}

class _SurahTile extends StatelessWidget {
  const _SurahTile(this.surah);
  final Surah surah;
  @override
  Widget build(BuildContext context) => ListTile(
        onTap: () => openReader(context, (surah: surah.number, ayah: 1)),
        leading: SizedBox(
          width: 32,
          child: Text(
            '${surah.number}',
            textAlign: TextAlign.center,
            style: context.type.titleMedium!.copyWith(color: context.inks.gold),
          ),
        ),
        title: Text(surah.name, style: context.type.titleMedium),
        subtitle: Text('${surah.meccan ? 'Makkiy' : 'Madaniy'} · ${surah.ayahs.length} oyat'),
        trailing: Text(surah.arabic, textDirection: TextDirection.rtl, style: quranStyle(22, context.inks.text).copyWith(height: 1.4)),
      );
}

class _AyahTile extends StatelessWidget {
  const _AyahTile(this.ayah);
  final AyahRef ayah;
  @override
  Widget build(BuildContext context) {
    final s = Services.of(context);
    final surah = s.quran.surah(ayah.surah);
    final tr = s.quran.translationOf(ayah);
    return ListTile(
      onTap: () => openReader(context, ayah),
      title: Text(
        surah.ayahs[ayah.ayah - 1].join(' '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textDirection: TextDirection.rtl,
        style: quranStyle(22, context.inks.text),
      ),
      subtitle: Text('${surah.name}, ${ayah.ayah}. ${s.store.latin ? toLatin(tr) : tr}', maxLines: 2, overflow: TextOverflow.ellipsis),
    );
  }
}
