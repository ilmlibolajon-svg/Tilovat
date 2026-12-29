import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../app.dart';
import '../audio/reciters.dart';
import '../data/quran.dart';
import '../data/store.dart';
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
      // Model oldindan ochiladi, mikrofon tugmasi bosilganda kutilmaydi.
      unawaited(_s.engine.prepare().then((_) {}, onError: (Object _) {}));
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(e))));
    }
  }

  Future<void> _play(int from) async {
    _followed = null;
    _closeSession();
    await _s.player.play(_surah, from, reciter: reciterById(_s.store.reciter), repeat: _s.store.repeat);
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
            Text(context.t('fromMemory'), style: context.type.titleLarge),
            const SizedBox(height: 8),
            Text(
              context.t('memorizeHint'),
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
              child: Text('${context.t('memorize')}: ${range.start.round()}–${range.end.round()}'),
            ),
          ]),
        ),
      ),
    );
    if (ok ?? false) await _recite(range.start.round(), range.end.round(), hidden: true);
  }

  Future<void> _ayahMenu(int ayah) async {
    final id = _s.quran.idOf((surah: _surah.number, ayah: ayah));
    final marked = _s.store.bookmarks.contains(id), t = _s.store.t;
    final action = await showModalBottomSheet<VoidCallback>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        Widget item(IconData icon, String label, VoidCallback fn) =>
            ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, fn));
        return SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${context.surahName(_surah)} $ayah', style: context.type.titleMedium),
            const SizedBox(height: 8),
            item(Icons.mic_none, t('recite'), () => _recite(ayah, _surah.ayahs.length, hidden: false)),
            item(Icons.visibility_off_outlined, t('memorize'), () => _pickRange(ayah)),
            item(Icons.volume_up_outlined, t('listen'), () => _play(ayah)),
            item(Icons.draw_outlined, t('traceLetters'), () {
              final words = _surah.ayahs[ayah - 1];
              openTracing(context, '${_surah.nameIn(t.code)} $ayah', [
                for (final (i, w) in words.indexed) (label: '${i + 1}', text: w),
              ]);
            }),
            item(marked ? Icons.bookmark_remove_outlined : Icons.bookmark_add_outlined,
                t(marked ? 'removeBookmark' : 'addBookmark'), () => _s.store.toggleBookmark(id)),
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
        title: Text(context.surahName(_surah)),
        actions: [
          Center(
            child: Text(
              '${context.t('juzN', s.quran.juzOf(_surah.firstId + _start - 1))} · ${context.t('pageN', s.quran.pageOf(_surah.firstId + _start - 1))}',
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
    final tr = s.store.translationOf((surah: _surah.number, ayah: a));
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
              semanticsLabel: hideTranslation && !outside ? '$a' : null,
              style: quranStyle(s.store.fontSize, inks.text),
            ),
          ),
          if (tr != null && !hideTranslation)
            _Translation(
              key: ValueKey((s.store.shownTranslation, id)),
              text: tr,
              note: s.store.noteOf((surah: _surah.number, ayah: a)),
              rtl: const {'fa', 'ur', 'ps', 'ug', 'ku', 'he', 'bm'}.contains(s.store.shownTranslation),
            ),
          if (s.store.bookmarks.contains(id))
            Align(alignment: AlignmentDirectional.centerStart, child: Icon(Icons.bookmark, size: 18, color: inks.gold, semanticLabel: context.t('bookmarks'))),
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
          IconButton.filledTonal(tooltip: context.t('stop'), onPressed: s.player.stop, icon: s.player.loading ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.stop))
        else
          IconButton.outlined(tooltip: context.t('listen'), onPressed: () => _play(_start), icon: const Icon(Icons.volume_up_outlined)),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: () => _recite(_start, _surah.ayahs.length, hidden: false),
            icon: const Icon(Icons.mic),
            label: Text('${context.t('recite')}: $_start'),
          ),
        ),
        const SizedBox(width: 10),
        IconButton.outlined(tooltip: context.t('memorize'), onPressed: () => _pickRange(_start), icon: const Icon(Icons.visibility_off_outlined)),
      ]);

  Widget _session(RecitationController r) {
    final muted = TextStyle(color: context.colors.onSurfaceVariant), t = context.t;
    switch (r.phase) {
      case Phase.idle || Phase.preparing:
        return Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Text(t('preparing')),
              const SizedBox(height: 10),
              const LinearProgressIndicator(),
            ]),
          ),
          TextButton(onPressed: _closeSession, child: Text(t('cancel'))),
        ]);
      case Phase.listening || Phase.finishing:
        final n = r.mistakes.length;
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text.rich(TextSpan(children: [
            TextSpan(text: r.cursor == null ? t('listening') : '${context.surahName(_surah)} ${r.cursor!.ayah}', style: context.type.titleMedium),
            TextSpan(text: n == 0 ? '   ${t('noMistakes')}' : '   ${t('mistakesN', n)}', style: n == 0 ? muted : TextStyle(color: context.inks.mistake)),
          ])),
          const SizedBox(height: 10),
          Row(children: [
            if (r.hidden) ...[
              Expanded(
                child: OutlinedButton(onPressed: r.phase == Phase.listening ? r.peek : null, child: Text(t('reveal'))),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: FilledButton(
                onPressed: r.phase == Phase.listening ? r.stop : null,
                child: Text(r.phase == Phase.listening ? t('finish') : t('checking')),
              ),
            ),
          ]),
        ]);
      case Phase.failed:
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t(r.error!), style: TextStyle(color: context.inks.mistake)),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: _closeSession, child: Text(context.t('close'))),
            const SizedBox(width: 8),
            FilledButton(onPressed: () => _recite(r.from, r.to, hidden: r.hidden), child: Text(t('retry'))),
          ]),
        ]);
      case Phase.done:
        return _summary(r, muted);
    }
  }

  Widget _summary(RecitationController r, TextStyle muted) {
    final list = r.mistakes.toList()..sort((a, b) => (a.at.ayah * 1000 + a.at.word).compareTo(b.at.ayah * 1000 + b.at.word));
    final heard = r.readWords > 0, t = context.t;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
        !heard ? t('notHeard') : list.isEmpty ? t('noMistakes') : t('mistakesN', list.length),
        style: context.type.titleLarge,
      ),
      Text(
        !heard
            ? t('speakUp')
            : [
                t('ayahsN', r.readAyahs),
                t('wordsN', r.readWords),
                if (r.peeks > 0) t('revealedN', r.peeks),
                if (_portion case final p?) t('nextReview', p.due.split('-').reversed.take(2).join('.')),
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
                    MistakeKind.wrong => t('wrongWord'),
                    MistakeKind.omitted => t('omittedWord'),
                    MistakeKind.added => t('addedWord'),
                    MistakeKind.skipped => t('skippedHere'),
                    MistakeKind.pronunciation => t('pronunciation'),
                  },
                ),
                subtitle: Text('${context.surahName(_surah)} ${m.at.ayah}'),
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
        Expanded(child: OutlinedButton(onPressed: () => _recite(r.from, r.to, hidden: r.hidden), child: Text(t('again')))),
        const SizedBox(width: 10),
        Expanded(child: FilledButton(onPressed: _closeSession, child: Text(context.t('close')))),
      ]),
    ]);
  }
}

/// Tarjima va, agar boʻlsa, bosilganda ochiladigan izohi.
class _Translation extends StatefulWidget {
  const _Translation({super.key, required this.text, required this.note, required this.rtl});
  final String text;
  final String? note;
  final bool rtl;
  @override
  State<_Translation> createState() => _TranslationState();
}

class _TranslationState extends State<_Translation> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final dir = widget.rtl ? TextDirection.rtl : TextDirection.ltr;
    final style = context.type.bodyMedium!.copyWith(color: context.colors.onSurfaceVariant, height: 1.5);
    final labels = MaterialLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.text, textDirection: dir, style: style),
        if (widget.note case final note?) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconButton(
              tooltip: _open ? labels.expandedIconTapHint : labels.collapsedIconTapHint,
              onPressed: () => setState(() => _open = !_open),
              icon: Icon(_open ? Icons.expand_less : Icons.notes, size: 20),
            ),
          ),
          if (_open) Text(note, textDirection: dir, style: style.copyWith(fontSize: 13)),
        ],
      ]),
    );
  }
}
