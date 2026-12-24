import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../writing/letters.dart';
import '../writing/trace.dart';
import 'theme.dart';

typedef TraceItem = ({String label, String text});

class WritingScreen extends StatelessWidget {
  const WritingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Services.of(context).store;
    return CustomScrollView(slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        sliver: SliverList.list(children: [
          Text('Yozish mashqi', style: context.type.headlineSmall),
          const SizedBox(height: 6),
          Text(
            'Xira harf ustidan barmoq yoki stilus bilan yozing. Oyat soʻzlarini yozish uchun mushafda oyatni bosing.',
            style: TextStyle(color: context.colors.onSurfaceVariant),
          ),
        ]),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        sliver: Directionality(
          textDirection: TextDirection.rtl,
          child: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 104, mainAxisSpacing: 8, crossAxisSpacing: 8, mainAxisExtent: 118),
            itemCount: letters.length,
            itemBuilder: (context, i) {
              final l = letters[i];
              final done = l.forms.where((f) => (store.writing[f.$2] ?? 0) >= 80).length;
              return Sheet(
                padding: const EdgeInsets.symmetric(vertical: 6),
                onTap: () => openTracing(context, '${l.name} harfi', [for (final f in l.forms) (label: f.$1, text: f.$2)]),
                child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Expanded(
                    child: FittedBox(
                      child: Text(
                        l.char,
                        style: quranStyle(40, Color.lerp(context.inks.text.withValues(alpha: .4), context.inks.text, done / l.forms.length)!)
                            .copyWith(height: 2.5),
                      ),
                    ),
                  ),
                  Text(l.name, style: context.type.labelLarge),
                  Text('$done/${l.forms.length}', textDirection: TextDirection.ltr, style: context.type.labelSmall!.copyWith(color: context.colors.onSurfaceVariant)),
                ]),
              );
            },
          ),
        ),
      ),
    ]);
  }
}

void openTracing(BuildContext context, String title, List<TraceItem> items) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => TraceScreen(title: title, items: items)));

class TraceScreen extends StatefulWidget {
  const TraceScreen({super.key, required this.title, required this.items});
  final String title;
  final List<TraceItem> items;
  @override
  State<TraceScreen> createState() => _TraceScreenState();
}

class _TraceScreenState extends State<TraceScreen> {
  int _i = 0;
  double _guide = .18;
  Size _size = Size.zero;
  GlyphLayout? _glyph;
  TraceResult? _result;
  final _strokes = <List<Offset>>[];
  int? _pointer;

  TraceItem get _item => widget.items[_i];

  Future<void> _fit(Size size) async {
    _size = size;
    final text = _item.text;
    final g = await GlyphLayout.fit(text, size);
    if (mounted && text == _item.text && size == _size) setState(() => _glyph = g);
  }

  void _go(int i) {
    setState(() {
      _i = i;
      _glyph = null;
      _result = null;
      _strokes.clear();
    });
    _fit(_size);
  }

  void _check() {
    final r = _glyph!.score(_strokes);
    setState(() => _result = r);
    if (r.passed) Services.read(context).store.logWriting(_item.text, r.score);
  }

  String _verdict(TraceResult r) {
    if (r.passed) return 'Juda yaxshi: ${r.score}%';
    if (r.missedParts > 0) return 'Nuqta yoki belgi qolib ketdi, davom eting.';
    if (r.accuracy < .8) return 'Chiziq harfdan chiqib ketdi. Sekinroq yozib koʻring.';
    return 'Harfning bir qismi yozilmadi, davom eting.';
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(children: [
            Row(children: [
              Expanded(child: Text(_item.label, style: context.type.titleMedium)),
              Text('${_i + 1} / ${widget.items.length}', style: TextStyle(color: context.colors.onSurfaceVariant)),
            ]),
            const SizedBox(height: 10),
            Expanded(
              child: Sheet(
                padding: EdgeInsets.zero,
                child: LayoutBuilder(builder: (context, c) {
                  if (c.biggest != _size) WidgetsBinding.instance.addPostFrameCallback((_) => _fit(c.biggest));
                  return Semantics(
                    label: 'Yozish maydoni: ${_item.text}',
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (e) {
                        if (_pointer != null) return;
                        _pointer = e.pointer;
                        setState(() {
                          _result = null;
                          _strokes.add([e.localPosition]);
                        });
                      },
                      onPointerMove: (e) {
                        if (e.pointer == _pointer) setState(() => _strokes.last.add(e.localPosition));
                      },
                      onPointerUp: (e) => e.pointer == _pointer ? _pointer = null : null,
                      onPointerCancel: (e) => e.pointer == _pointer ? _pointer = null : null,
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _TracePainter(_glyph, _item.text, _strokes, _guide, context.inks, r),
                      ),
                    ),
                  );
                }),
              ),
            ),
            SizedBox(
              height: 44,
              child: Center(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    r == null ? '' : _verdict(r),
                    style: TextStyle(fontWeight: FontWeight.w600, color: r?.passed ?? false ? context.inks.correct : context.inks.mistake),
                  ),
                ),
              ),
            ),
            Row(children: [
              const Text('Xiralik'),
              Expanded(
                child: Slider(
                  max: .5,
                  value: _guide,
                  semanticFormatterCallback: (v) => v == 0 ? 'Harf yashirin' : '${(v * 200).round()}%',
                  onChanged: (v) => setState(() => _guide = v),
                ),
              ),
              IconButton(
                tooltip: 'Oxirgi chiziqni bekor qilish',
                onPressed: _strokes.isEmpty ? null : () => setState(() {
                  _strokes.removeLast();
                  _result = null;
                }),
                icon: const Icon(Icons.undo),
              ),
              IconButton(
                tooltip: 'Tozalash',
                onPressed: _strokes.isEmpty ? null : () => setState(() {
                  _strokes.clear();
                  _result = null;
                }),
                icon: const Icon(Icons.delete_outline),
              ),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              IconButton.outlined(tooltip: 'Oldingi', onPressed: _i == 0 ? null : () => _go(_i - 1), icon: const Icon(Icons.chevron_left)),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                  onPressed: r?.passed ?? false
                      ? () => _i + 1 < widget.items.length ? _go(_i + 1) : Navigator.pop(context)
                      : _strokes.isEmpty || _glyph == null
                          ? null
                          : _check,
                  child: Text(!(r?.passed ?? false) ? 'Tekshirish' : _i + 1 < widget.items.length ? 'Keyingisi' : 'Tugatish'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Keyingi',
                onPressed: _i + 1 < widget.items.length ? () => _go(_i + 1) : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter(this.glyph, this.text, this.strokes, this.guide, this.inks, this.result);
  final GlyphLayout? glyph;
  final String text;
  final List<List<Offset>> strokes;
  final double guide;
  final Inks inks;
  final TraceResult? result;

  @override
  void paint(Canvas canvas, Size size) {
    final g = glyph;
    if (g == null) return;
    if (guide > 0) g.paint(canvas, text, inks.text.withValues(alpha: guide));
    final pen = Paint()
      ..color = result?.passed ?? false ? inks.correct : inks.text
      ..strokeWidth = g.brush
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      if (s.length == 1) {
        canvas.drawCircle(s.first, g.brush / 2, Paint()..color = pen.color);
      } else {
        canvas.drawPath(Path()..addPolygon(s, false), pen);
      }
    }
  }

  @override
  bool shouldRepaint(_TracePainter old) => true;
}
