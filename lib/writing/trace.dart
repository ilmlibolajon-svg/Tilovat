import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// Ikkilik toʻr: harf siyohi yoki foydalanuvchi chizigʻi qoplagan kataklar.
class Mask {
  Mask(this.width, this.height) : cells = Uint8List(width * height);
  Mask.of(this.width, this.height, this.cells);

  final int width, height;
  final Uint8List cells;

  bool at(int x, int y) => x >= 0 && y >= 0 && x < width && y < height && cells[y * width + x] != 0;

  void disc(double cx, double cy, double r) {
    for (var y = max(0, (cy - r).floor()); y <= min(height - 1, (cy + r).ceil()); y++) {
      for (var x = max(0, (cx - r).floor()); x <= min(width - 1, (cx + r).ceil()); x++) {
        final dx = x + .5 - cx, dy = y + .5 - cy;
        if (dx * dx + dy * dy <= r * r) cells[y * width + x] = 1;
      }
    }
  }

  Mask dilate(double r) {
    final out = Mask(width, height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (at(x, y)) out.disc(x + .5, y + .5, r);
      }
    }
    return out;
  }

  /// Bir-biriga tegmagan boʻlaklar: harf tanasi, nuqtalar, harakatlar.
  List<List<int>> parts() {
    final seen = Uint8List(cells.length), out = <List<int>>[];
    for (var i = 0; i < cells.length; i++) {
      if (cells[i] == 0 || seen[i] != 0) continue;
      final part = [i];
      seen[i] = 1;
      for (var k = 0; k < part.length; k++) {
        final x = part[k] % width, y = part[k] ~/ width;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (!at(x + dx, y + dy)) continue;
            final j = (y + dy) * width + x + dx;
            if (seen[j] == 0) {
              seen[j] = 1;
              part.add(j);
            }
          }
        }
      }
      if (part.length > 2) out.add(part);
    }
    return out;
  }
}

class TraceResult {
  const TraceResult(this.coverage, this.accuracy, this.missedParts);

  /// Harfning qancha qismi ustidan yurilgan.
  final double coverage;

  /// Chizilgan chiziqning qancha qismi harf ustida.
  final double accuracy;

  /// Umuman chizilmay qolgan alohida boʻlaklar (odatda nuqta yoki harakat).
  final int missedParts;

  int get score => (100 * min(coverage, accuracy)).round();
  bool get passed => coverage >= .8 && accuracy >= .8 && missedParts == 0;
}

/// [strokes] va [brush] (qalam yoʻgʻonligi) toʻr birligida.
TraceResult scoreTrace(Mask glyph, List<List<Offset>> strokes, double brush) {
  final painted = Mask(glyph.width, glyph.height);
  final near = glyph.dilate(brush * .6);
  var total = 0, inside = 0;
  for (final s in strokes) {
    for (var i = 0; i < s.length; i++) {
      final a = i == 0 ? s[i] : s[i - 1], b = s[i];
      final n = max(1, (b - a).distance.ceil());
      for (var k = 1; k <= n; k++) {
        final p = Offset.lerp(a, b, k / n)!;
        painted.disc(p.dx, p.dy, brush * .75);
        total++;
        if (near.at(p.dx.floor(), p.dy.floor())) inside++;
      }
    }
  }
  final parts = glyph.parts();
  var ink = 0, covered = 0, missed = 0;
  for (final p in parts) {
    final c = p.where((i) => painted.cells[i] != 0).length;
    ink += p.length;
    covered += c;
    if (c < p.length * .4) missed++;
  }
  return TraceResult(ink == 0 ? 0 : covered / ink, total == 0 ? 0 : inside / total, missed);
}

/// Matnning maydonga markazlab, sigʻdirib joylashtirilgan koʻrinishi.
class GlyphLayout {
  GlyphLayout._(this.painter, this.scale, this.offset, this.brush, this.mask);

  static const _probe = 100.0;

  /// Baholash toʻridagi bitta katakning mantiqiy piksellardagi oʻlchami.
  static const cell = 2.5;

  final TextPainter painter;
  final double scale;
  final Offset offset;
  final double brush;
  final Mask mask;

  static TextPainter _text(String text, Color color) => TextPainter(
        text: TextSpan(text: text, style: TextStyle(fontFamily: 'AmiriQuran', fontSize: _probe, color: color)),
        textDirection: TextDirection.rtl,
        textScaler: TextScaler.noScaling,
      )..layout();

  static Future<Mask> _raster(Size size, void Function(ui.Canvas) draw) async {
    final rec = ui.PictureRecorder();
    draw(ui.Canvas(rec));
    final w = size.width.ceil(), h = size.height.ceil();
    final pic = rec.endRecording();
    final img = await pic.toImage(w, h);
    final data = (await img.toByteData())!.buffer.asUint8List();
    img.dispose();
    pic.dispose();
    final cells = Uint8List(w * h);
    for (var i = 0; i < cells.length; i++) {
      cells[i] = data[i * 4 + 3] > 100 ? 1 : 0;
    }
    return Mask.of(w, h, cells);
  }

  static Future<GlyphLayout> fit(String text, Size area, {double padding = 32}) async {
    final p = _text(text, const Color(0xFF000000));
    // Shrift qatori siyohdan ancha baland, shuning uchun siyohning haqiqiy chegarasini oʻlchaymiz.
    const m = 60.0;
    final probe = await _raster(Size(p.width + 2 * m, p.height + 2 * m), (c) => p.paint(c, const Offset(m, m)));
    var l = probe.width, t = probe.height, r = 0, b = 0;
    for (var y = 0; y < probe.height; y++) {
      for (var x = 0; x < probe.width; x++) {
        if (!probe.at(x, y)) continue;
        l = min(l, x);
        r = max(r, x + 1);
        t = min(t, y);
        b = max(b, y + 1);
      }
    }
    final ink = Rect.fromLTRB(l - m, t - m, r - m, b - m);
    final scale = min(min((area.width - 2 * padding) / ink.width, (area.height - 2 * padding) / ink.height), 4.2);
    final offset = area.center(Offset.zero) - ink.center * scale;
    final mask = await _raster(area / cell, (c) {
      c.scale(1 / cell);
      c.translate(offset.dx, offset.dy);
      c.scale(scale);
      p.paint(c, Offset.zero);
    });
    return GlyphLayout._(p, scale, offset, (scale * 8).clamp(7, 34).toDouble(), mask);
  }

  void paint(ui.Canvas canvas, String text, Color color) {
    canvas
      ..save()
      ..translate(offset.dx, offset.dy)
      ..scale(scale);
    _text(text, color).paint(canvas, Offset.zero);
    canvas.restore();
  }

  TraceResult score(List<List<Offset>> strokes) =>
      scoreTrace(mask, [for (final s in strokes) [for (final p in s) p / cell]], brush / cell);
}
