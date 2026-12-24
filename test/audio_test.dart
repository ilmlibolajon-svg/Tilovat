import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tilovat/audio/audio_files.dart';

void main() {
  late Directory dir;
  late HttpServer server;
  late AudioFiles files;
  var requests = 0;
  var failures = 0;

  setUp(() async {
    requests = 0;
    dir = await Directory.systemTemp.createTemp('tilovat');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      if (requests++ < failures) {
        // Birinchisi server xatosi, keyingisi yarmida uzilgan yuklama.
        if (requests == 1) {
          r.response.statusCode = 503;
          await r.response.close();
        } else {
          final s = await r.response.detachSocket(writeHeaders: false);
          s.write('HTTP/1.1 200 OK\r\nContent-Length: 100\r\n\r\nyarim');
          await s.flush();
          s.destroy();
        }
        return;
      }
      r.response.write('toʻliq ovoz');
      await r.response.close();
    });
    files = AudioFiles(root: () async => dir, pause: const Duration(milliseconds: 1));
  });

  tearDown(() async {
    await server.close(force: true);
    await dir.delete(recursive: true);
  });

  String url() => 'http://127.0.0.1:${server.port}/data/Qori/001001.mp3';

  test('uzilishlardan keyin oʻzi qayta yuklaydi va faylni saqlab qoladi', () async {
    failures = 2;
    final u = url();
    final path = await files.get(u);
    expect(File(path).readAsStringSync(), 'toʻliq ovoz');
    expect(requests, 3);
    await server.close(force: true);
    expect(await files.get(u), path, reason: 'ikkinchi marta internet kerak emas');
  });

  test('yuklab boʻlmasa, yarim fayl qolmaydi', () async {
    failures = 99;
    await expectLater(files.get(url()), throwsA(isA<Exception>()));
    expect(requests, 4);
    expect(dir.listSync(recursive: true).where((f) => f.path.endsWith('.mp3')), isEmpty);
  });
}
