import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../app.dart';
import '../audio/player.dart';
import '../data/quran.dart';
import '../data/store.dart';
import '../data/translit.dart';
import '../recitation/controller.dart';
import '../recitation/engine.dart';
import 'theme.dart';
import 'writing.dart';

/// [memorizeTo] berilsa, [at] dan shu oyatgacha yodlash mashqi darhol boshlanadi.
void openReader(BuildContext context, AyahRef at, {int? memorizeTo}) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ReaderScreen(at: at, memorizeTo: memorizeTo)));

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.at, this.memorizeTo});
  final AyahRef at;
  final int? memorizeTo;
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _scroll = ItemScrollController();
  final _positions = ItemPositionsListener.create();
  late final Services _s = Services.read(context);
  late final Surah _surah = _s.quran.surah(widget.at.surah);

  /// Tilovat va tinglash shu oyatdan boshlanadi.
  late int _start = widget.at.ayah;
  RecitationController? _rec;
  int? _followed;
  bool _logged = false;
  Portion? _portion;

  @override
  void initState() {
    super.initState();
    _positions.itemPositions.addListener(_onScroll);
    _s.player.addListener(_followPlayer);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _s.store.setLastRead(_s.quran.idOf(widget.at));
      if (widget.memorizeTo case final to?) _recite(widget.at.ayah, to, hidden: true);
    });
  }

  @override
  void dispose() {
    _positions.itemPositions.removeListener(_onScroll);
    _s.player.removeListener(_followPlayer);
    unawaited(_s.player.stop());
    _rec?.dispose();
    super.dispose();
  }

  // 0-element sarlavha, shuning uchun roʻyxat indeksi oyat raqamiga teng.
  void _onScroll() {
    if (_rec?.running ?? false) return;
    final shown = _positions.itemPositions.value.where((p) => p.itemTrailingEdge > .15);
    if (shown.isEmpty) return;
    final first = shown.map((p) => p.index).reduce((a, b) => a < b ? a : b).clamp(1, _surah.ayahs.length);
    if (first != _start && !_s.player.playing) setState(() => _start = first);
    _s.store.setLastRead(_s.quran.idOf((surah: _surah.number, ayah: first)));
  }

  void _follow(int ayah) {
    if (ayah == _followed || !_scroll.isAttached) return;
    _followed = ayah;
    unawaited(_scroll.scrollTo(index: ayah, alignment: .12, duration: const Duration(milliseconds: 450), curve: Curves.easeInOut));
  }

  void _followPlayer() {
    if (!mounted) return;
    if (_s.player.current case final a?) _follow(a.ayah);
    if (_s.player.error case final e?) {
      _s.player.error = null;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e)));
    }
  }

  Future<void> _play(int from) async {
    _followed = null;
    _closeSession();
    await _s.player.play(_surah, from, reciter: reciters[_s.store.reciter], repeat: _s.store.repeat);
  }

  Future<void> _recite(int from, int to, {required bool hidden}) async {
    await _s.player.stop();
    if (!mounted) return;
    _closeSession();
    final rec = RecitationController(_s.engine, _surah, from: from, to: to, hidden: hidden, pronunciation: _s.store.pronunciation)
      ..addListener(_onRecitation);
    _followed = null;
    _logged = false;
    _portion = null;
    setState(() => _rec = rec);
    _follow(from);
    await rec.start();
  }

  void _onRecitation() {
    final r = _rec!;
    if (r.cursor case final c? when r.running) _follow(c.ayah);
    if (r.phase == Phase.done && !_logged) {
      _logged = true;
      if (r.readWords == 0) return;
      final wrong = {for (final m in r.mistakes) '${m.at.surah}:${m.at.ayah}:${m.at.word}'};
      _s.store.logRecitation(ayahs: r.readAyahs, words: r.readWords, mistakes: wrong);
      if (r.hidden && r.complete) {
        _portion = _s.store.logMemorization(_surah.number, r.from, r.to, words: r.totalWords, slips: wrong.length + r.peeks);
      }
    }
  }

  void _closeSession() {
    final r = _rec;
    if (r == null) return;
    setState(() => _rec = null);
    r
      ..removeListener(_onRecitation)
      ..dispose();
  }

  Future<void> _pickRange(int from) async {
    final n = _surah.ayahs.length;
    var range = RangeValues(from.toDouble(), (from + 4).clamp(from, n).toDouble());
    final ok = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, set) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Qaysi oyatlarni yoddan oʻqiysiz?', style: context.type.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Soʻzlar yashirinadi va toʻgʻri oʻqiganingiz sari ochiladi.',
              style: TextStyle(color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            if (n > 1)
              RangeSlider(
                min: 1,
                max: n.toDouble(),
                divisions: n - 1,
                values: range,
                labels: RangeLabels('${range.start.round()}', '${range.end.round()}'),
                onChanged: (v) => set(() => range = v),
              ),
            const SizedBox(height: 8),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              onPressed: () => Navigator.pop(context, true),
              child: Text('${range.start.round()}–${range.end.round()}-oyatlarni yodlash'),
            ),
          ]),
        ),
      ),
    );
    if (ok ?? false) await _recite(range.start.round(), range.end.round(), hidden: true);
  }

  Future<void> _ayahMenu(int ayah) async {
    final id = _s.quran.idOf((surah: _surah.number, ayah: ayah));
    final marked = _s.store.bookmarks.contains(id);
    final action = await showModalBottomSheet<VoidCallback>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        Widget item(IconData icon, String label, VoidCallback fn) =>
            ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, fn));
        return SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${_surah.name}, $ayah-oyat', style: context.type.titleMedium),
            const SizedBox(height: 8),
            item(Icons.mic_none, 'Shu yerdan tilovat qilish', () => _recite(ayah, _surah.ayahs.length, hidden: false)),
            item(Icons.visibility_off_outlined, 'Yodlash', () => _pickRange(ayah)),
            item(Icons.volume_up_outlined, 'Qoridan tinglash', () => _play(ayah)),
            item(Icons.draw_outlined, 'Xira harflar ustidan yozish', () {
              final words = _surah.ayahs[ayah - 1];
              openTracing(context, '${_surah.name}, $ayah-oyat', [
                for (final (i, w) in words.indexed) (label: '${i + 1}-soʻz', text: w),
              ]);
            }),
            item(marked ? Icons.bookmark_remove_outlined : Icons.bookmark_add_outlined,
                marked ? 'Xatchoʻpni olib tashlash' : 'Xatchoʻp qoʻyish', () => _s.store.toggleBookmark(id)),
          ]),
        );
      },
    );
    if (mounted) action?.call();
  }

  @override
  Widget build(BuildContext context) {
    final s = Services.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_surah.name),
        actions: [
          Center(
            child: Text(
              '${s.quran.juzOf(_surah.firstId + _start - 1)}-pora, ${s.quran.pageOf(_surah.firstId + _start - 1)}-bet',
              style: context.type.bodySmall!.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([s.player, _rec]),
        builder: (context, _) => Column(children: [
          Expanded(
            child: ScrollablePositionedList.builder(
              itemScrollController: _scroll,
              itemPositionsListener: _positions,
              initialScrollIndex: widget.at.ayah == 1 ? 0 : widget.at.ayah,
              itemCount: _surah.ayahs.length + 1,
              itemBuilder: (context, i) => i == 0 ? _header() : _ayah(s, i),
            ),
          ),
          _panel(s),
        ]),
      ),
    );
  }

  Widget _header() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        child: Column(children: [
          Text('سُورَةُ ${_surah.arabic}', textDirection: TextDirection.rtl, style: quranStyle(28, context.inks.gold)),
          if (_surah.hasBasmala)
            Text('بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ', textDirection: TextDirection.rtl, style: quranStyle(26, context.inks.text)),
        ]),
      );

  Widget _ayah(Services s, int a) {
    final rec = _rec, inks = context.inks;
    final words = _surah.ayahs[a - 1];
    final id = _surah.firstId + a - 1;
    final sounding = s.player.current == (surah: _surah.number, ayah: a);
    final outside = rec != null && (a < rec.from || a > rec.to);
    final tr = s.quran.translationOf((surah: _surah.number, ayah: a));
    final hideTranslation = rec != null && rec.hidden && rec.phase != Phase.done;

    TextStyle? style(int w) {
      if (rec == null || outside) return null;
      if (!rec.visible(a, w)) {
        return TextStyle(color: Colors.transparent, decoration: TextDecoration.underline, decorationColor: inks.faint);
      }
      return switch (rec.markOf(a, w)) {
        WordMark.mistake => TextStyle(color: inks.mistake),
        WordMark.current => TextStyle(color: inks.correct, backgroundColor: inks.correct.withValues(alpha: .14)),
        WordMark.read => TextStyle(color: inks.correct),
        WordMark.unread => null,
      };
    }

    return InkWell(
      onTap: rec?.running ?? false ? null : () => _ayahMenu(a),
      child: Container(
        color: sounding ? context.colors.primary.withValues(alpha: .08) : null,
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Opacity(
            opacity: outside && rec.running ? .35 : 1,
            child: Text.rich(
              TextSpan(children: [
                for (final (i, w) in words.indexed) ...[TextSpan(text: w, style: style(i + 1)), const TextSpan(text: ' ')],
                TextSpan(text: '\u06dd${arabicDigits(a)}', style: TextStyle(color: inks.gold)),
              ]),
              textDirection: TextDirection.rtl,
              // Yashirin soʻzlarni ekran oʻqigich ham aytib qoʻymasin.
              semanticsLabel: hideTranslation && !outside ? '$a-oyat, yashirin' : null,
              style: quranStyle(s.store.fontSize, inks.text),
            ),
          ),
          if (s.store.showTranslation && !hideTranslation)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                s.store.latin ? toLatin(tr) : tr,
                style: context.type.bodyMedium!.copyWith(color: context.colors.onSurfaceVariant, height: 1.5),
              ),
            ),
          if (s.store.bookmarks.contains(id))
            Align(alignment: Alignment.centerLeft, child: Icon(Icons.bookmark, size: 18, color: inks.gold, semanticLabel: 'Xatchoʻp')),
        ]),
      ),
    );
  }

  Widget _panel(Services s) {
    final rec = _rec;
    return Material(
      color: context.colors.surfaceContainer,
      shape: Border(top: BorderSide(color: context.colors.outlineVariant)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: rec == null ? _actions(s) : _session(rec),
        ),
      ),
    );
  }

  Widget _actions(Services s) => Row(children: [
        if (s.player.playing)
          IconButton.filledTonal(tooltip: 'Toʻxtatish', onPressed: s.player.stop, icon: const Icon(Icons.stop))
        else
          IconButton.outlined(tooltip: 'Qoridan tinglash', onPressed: () => _play(_start), icon: const Icon(Icons.volume_up_outlined)),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: () => _recite(_start, _surah.ayahs.length, hidden: false),
            icon: const Icon(Icons.mic),
            label: Text('$_start-oyatdan tilovat'),
          ),
        ),
        const SizedBox(width: 10),
        IconButton.outlined(tooltip: 'Yodlash', onPressed: () => _pickRange(_start), icon: const Icon(Icons.visibility_off_outlined)),
      ]);

  Widget _session(RecitationController r) {
    final muted = TextStyle(color: context.colors.onSurfaceVariant);
    switch (r.phase) {
      case Phase.idle || Phase.preparing:
        return Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Text(r.engine.ready ? 'Mikrofon ochilmoqda…' : 'Ovoz modeli yuklanmoqda (bir marta, 34 MB)'),
              const SizedBox(height: 10),
              LinearProgressIndicator(value: r.engine.ready || r.progress == 0 || r.progress >= 1 ? null : r.progress),
            ]),
          ),
          TextButton(onPressed: _closeSession, child: const Text('Bekor qilish')),
        ]);
      case Phase.listening || Phase.finishing:
        final n = r.mistakes.length;
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text.rich(TextSpan(children: [
            TextSpan(text: r.cursor == null ? 'Tinglayapman, oʻqing' : '${r.cursor!.ayah}-oyat', style: context.type.titleMedium),
            TextSpan(text: n == 0 ? '   Xato yoʻq' : '   $n ta xato', style: n == 0 ? muted : TextStyle(color: context.inks.mistake)),
          ])),
          const SizedBox(height: 10),
          Row(children: [
            if (r.hidden) ...[
              Expanded(
                child: OutlinedButton(onPressed: r.phase == Phase.listening ? r.peek : null, child: const Text('Soʻzni ochish')),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: FilledButton(
                onPressed: r.phase == Phase.listening ? r.stop : null,
                child: Text(r.phase == Phase.listening ? 'Tugatish' : 'Tekshirilmoqda…'),
              ),
            ),
          ]),
        ]);
      case Phase.failed:
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(r.error!, style: TextStyle(color: context.inks.mistake)),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: _closeSession, child: const Text('Yopish')),
            const SizedBox(width: 8),
            FilledButton(onPressed: () => _recite(r.from, r.to, hidden: r.hidden), child: const Text('Qayta urinish')),
          ]),
        ]);
      case Phase.done:
        return _summary(r, muted);
    }
  }

  Widget _summary(RecitationController r, TextStyle muted) {
    final list = r.mistakes.toList()..sort((a, b) => (a.at.ayah * 1000 + a.at.word).compareTo(b.at.ayah * 1000 + b.at.word));
    final heard = r.readWords > 0;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
        !heard ? 'Tilovat eshitilmadi' : list.isEmpty ? 'Xatosiz oʻqidingiz' : '${list.length} ta xato topildi',
        style: context.type.titleLarge,
      ),
      Text(
        !heard
            ? 'Telefonni yaqinroq tutib, ovoz chiqarib oʻqing.'
            : [
                '${r.readAyahs} oyat, ${r.readWords} soʻz',
                if (r.peeks > 0) '${r.peeks} soʻz ochib koʻrildi',
                if (_portion case final p?) 'keyingi takror ${p.due.split('-').reversed.take(2).join('.')}',
              ].join(' · '),
        style: muted,
      ),
      if (list.isNotEmpty)
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 190),
          child: ListView(shrinkWrap: true, children: [
            for (final m in list)
              ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () {
                  _followed = null;
                  _follow(m.at.ayah);
                },
                title: Text(
                  switch (m.kind) {
                    MistakeKind.wrong => 'Boshqa soʻz oʻqildi',
                    MistakeKind.omitted => 'Soʻz tushib qoldi',
                    MistakeKind.added => 'Ortiqcha soʻz qoʻshildi',
                    MistakeKind.skipped => 'Shu joydan oʻtkazib yuborildi',
                    MistakeKind.pronunciation => 'Talaffuz: ${m.detail}',
                  },
                ),
                subtitle: Text('${m.at.ayah}-oyat, ${m.at.word}-soʻz'),
                trailing: Text(
                  _surah.ayahs[m.at.ayah - 1][m.at.word - 1],
                  textDirection: TextDirection.rtl,
                  style: quranStyle(24, context.inks.mistake).copyWith(height: 1.5),
                ),
              ),
          ]),
        ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: () => _recite(r.from, r.to, hidden: r.hidden), child: const Text('Qayta oʻqish'))),
        const SizedBox(width: 10),
        Expanded(child: FilledButton(onPressed: _closeSession, child: const Text('Yopish'))),
      ]),
    ]);
  }
}
