import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Ovoz modeli ilovaning ichida keladi. SDK fayllarni manzil boʻyicha oʻqigani uchun, ular bir marta
/// qurilma papkasiga chiqariladi va SDK oʻz nusxasini olgach oʻchiriladi. Internet ishtirok etmaydi.
class ModelFiles {
  static const _files = [
    'models/tilawa-v3-lite-c16-l256-int8/1/model.onnx',
    'models/tilawa-v5-word-microscope-int8/1/model.onnx',
    'reference/ref-v3.json',
  ];

  static Future<Directory> _dir() async => Directory('${(await getApplicationSupportDirectory()).path}/tilawa-v3');

  static Future<String> base() async =>
      kIsWeb ? Uri.base.resolve('assets/assets/tilawa/').toString() : Uri.directory((await _dir()).path).toString();

  static Future<void> unpack() async {
    if (kIsWeb) return;
    final dir = await _dir();
    for (final f in _files) {
      final data = await rootBundle.load('assets/tilawa/$f');
      final out = File('${dir.path}/$f');
      await out.parent.create(recursive: true);
      await out.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
      rootBundle.evict('assets/tilawa/$f');
    }
  }

  static Future<void> clean() async {
    if (kIsWeb) return;
    final dir = await _dir();
    if (dir.existsSync()) await dir.delete(recursive: true);
  }
}
