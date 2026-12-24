import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/quran.dart';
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
    final s = Services.of(context), t = context.t;
    final q = _query.text.trim();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: TextField(
          controller: _query,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: t('searchHint'),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: q.isEmpty
                ? IconButton(
                    tooltip: t('findByVoice'),
                    icon: const Icon(Icons.mic_none),
                    onPressed: () => findByVoice(context),
                  )
                : IconButton(
                    tooltip: t('clear'),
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
              segments: [
                ButtonSegment(value: 0, label: Text(t('surahs'))),
                ButtonSegment(value: 1, label: Text(t('juzs'))),
                ButtonSegment(value: 2, label: Text(t('bookmarks'))),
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
            title: Text(context.t('juzN', i + 1), style: context.type.titleMedium),
            subtitle: Text('${context.surahName(s.quran.surah(r.surah))} ${r.ayah} · ${context.t('pageN', s.quran.pageOf(id))}'),
          );
        },
      );

  Widget _bookmarks(Services s) {
    final ids = s.store.bookmarks.toList()..sort();
    if (ids.isEmpty) return _Empty(s.store.t('noBookmarks'));
    return ListView(children: [for (final id in ids) _AyahTile(s.quran.refOf(id))]);
  }

  Widget _results(Services s, String q) {
    final surahs = s.quran.findSurahs(q), ayahs = s.quran.findAyahs(q, translation: s.store.translation);
    if (surahs.isEmpty && ayahs.isEmpty) {
      return _Empty(s.store.t('noResults'));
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
        title: Text(context.surahName(surah), style: context.type.titleMedium),
        subtitle: Text('${context.t(surah.meccan ? 'meccan' : 'medinan')} · ${context.t('ayahsN', surah.ayahs.length)}'),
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
    final tr = s.store.translationOf(ayah) ?? '';
    return ListTile(
      onTap: () => openReader(context, ayah),
      title: Text(
        surah.ayahs[ayah.ayah - 1].join(' '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textDirection: TextDirection.rtl,
        style: quranStyle(22, context.inks.text),
      ),
      subtitle: Text('${context.surahName(surah)} ${ayah.ayah}. $tr', maxLines: 2, overflow: TextOverflow.ellipsis),
    );
  }
}
