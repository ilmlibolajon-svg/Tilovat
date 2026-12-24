import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/quran.dart';

typedef Reciter = ({String name, String folder});

/// everyayah.com dagi oyatma-oyat yozuvlar.
const reciters = <Reciter>[
  (name: 'Mishari Roshid al-Afasiy', folder: 'Alafasy_128kbps'),
  (name: 'Mahmud Xalil al-Husoriy', folder: 'Husary_128kbps'),
  (name: 'Al-Husoriy (oʻrgatuvchi)', folder: 'Husary_Muallim_128kbps'),
  (name: 'Muhammad Siddiq al-Minshoviy', folder: 'Minshawy_Murattal_128kbps'),
  (name: 'Abdulbosit Abdussamad', folder: 'Abdul_Basit_Murattal_192kbps'),
  (name: 'Abdurrahmon as-Sudays', folder: 'Abdurrahmaan_As-Sudais_192kbps'),
];

String ayahUrl(Reciter r, AyahRef a) =>
    'https://everyayah.com/data/${r.folder}/${'${a.surah}'.padLeft(3, '0')}${'${a.ayah}'.padLeft(3, '0')}.mp3';

/// Suradagi oyatlarni ketma-ket, har birini kerakli marta takrorlab eshittiradi.
class AyahPlayer extends ChangeNotifier {
  AudioPlayer? _player;
  int _run = 0;
  AyahRef? current;
  bool playing = false;
  String? error;

  Future<void> play(Surah surah, int from, {required Reciter reciter, int repeat = 1}) async {
    final run = ++_run;
    final p = _player ??= AudioPlayer();
    error = null;
    playing = true;
    try {
      for (var a = from; a <= surah.ayahs.length; a++) {
        current = (surah: surah.number, ayah: a);
        notifyListeners();
        await p.setUrl(ayahUrl(reciter, current!));
        for (var i = 0; i < repeat; i++) {
          if (run != _run) return;
          await p.seek(Duration.zero);
          unawaited(p.play());
          await p.processingStateStream.firstWhere((s) => s == ProcessingState.completed || run != _run);
          await p.pause();
        }
        if (run != _run) return;
      }
      _finish();
    } catch (_) {
      if (run != _run) return;
      error = 'Tilovatni yuklab boʻlmadi. Internetni tekshirib koʻring.';
      _finish();
    }
  }

  void _finish() {
    playing = false;
    current = null;
    notifyListeners();
  }

  Future<void> stop() async {
    _run++;
    if (playing) _finish();
    await _player?.stop();
  }

  @override
  void dispose() {
    _run++;
    _player?.dispose();
    super.dispose();
  }
}
