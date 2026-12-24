import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Bir marta eshitilgan yozuv telefonda qoladi va keyin internetsiz ochiladi.
class AudioFiles {
  AudioFiles({Future<Directory> Function()? root, this.pause = const Duration(seconds: 1)}) : _root = root ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _root;
  final Duration pause;
  final _running = <String, Future<String>>{};

  Future<String> get(String url) => _running[url] ??= _get(url).whenComplete(() {
        // Natija qaytarilmaydi: aks holda Future oʻzini oʻzi kutib qoladi.
        _running.remove(url);
      });

  Future<String> _get(String url) async {
    final dir = Directory('${(await _root()).path}/audio');
    final file = File('${dir.path}/${Uri.parse(url).pathSegments.skip(1).join('_')}');
    if (file.existsSync()) return file.path;
    await dir.create(recursive: true);
    for (var attempt = 1; ; attempt++) {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
      final part = File('${file.path}.part');
      try {
        final res = await (await client.getUrl(Uri.parse(url))).close();
        if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}', uri: Uri.parse(url));
        await res.timeout(const Duration(seconds: 20)).pipe(part.openWrite());
        // Uzilib qolgan yuklama toʻliq fayl oʻrniga oʻtib ketmasin.
        if (res.contentLength >= 0 && await part.length() != res.contentLength) throw const HttpException('Incomplete');
        return (await part.rename(file.path)).path;
      } catch (_) {
        if (attempt == 4) rethrow;
        await Future<void>.delayed(pause * (attempt * attempt));
      } finally {
        client.close(force: true);
      }
    }
  }
}
