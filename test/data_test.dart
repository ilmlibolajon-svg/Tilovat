import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tilovat/audio/reciters.dart';
import 'package:tilovat/data/quran.dart';
import 'package:tilovat/data/store.dart';
import 'package:tilovat/data/surah_names.dart';
import 'package:tilovat/data/translit.dart';

Quran loadQuran() => Quran.parse(File('assets/data/quran.json').readAsStringSync());

List<List<String>> loadTranslation(String code) => [
      for (final s in jsonDecode(utf8.decode(gzip.decode(File('assets/translations/$code.json.gz').readAsBytesSync()))) as List)
        (s as List).cast<String>(),
    ];

Map<String, dynamic> readJson(String path) => jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final q = loadQuran();
  final uz = loadTranslation('uz');

  test('Qurʼon toʻliq: 114 sura, 6236 oyat', () {
    expect(q.surahs.length, 114);
    expect(surahNames.length, 114);
    expect(q.surahs.last.firstId + q.surahs.last.ayahs.length - 1, 6236);
    for (final id in [1, 7, 8, 293, 6236]) {
      expect(q.idOf(q.refOf(id)), id);
    }
  });

  test('pora va betlar', () {
    expect(q.juzOf(q.idOf((surah: 2, ayah: 141))), 1);
    expect(q.juzOf(q.idOf((surah: 2, ayah: 142))), 2);
    expect(q.juzOf(q.idOf((surah: 78, ayah: 1))), 30);
    expect(q.pageOf(q.idOf((surah: 2, ayah: 255))), 42);
    expect(q.pageOf(6236), 604);
  });

  test('qidiruv: raqam, sura nomi, tarjima (ikki yozuvda), harakatsiz arabcha', () {
    expect(q.findAyahs('2:255'), [(surah: 2, ayah: 255)]);
    expect(q.findAyahs('2:287'), isEmpty);
    expect(q.findSurahs('yosin').single.number, 36);
    expect(q.findSurahs("an'om").single.number, 6);
    expect(q.findAyahs('parvardigori', translation: uz), q.findAyahs('Парвардигори', translation: uz));
    expect(q.findAyahs('parvardigori', translation: uz), contains((surah: 1, ayah: 2)));
    expect(q.findAyahs('الحمد لله رب العالمين'), contains((surah: 1, ayah: 2)));
    expect(q.findAyahs('قل هو الله أحد'), contains((surah: 112, ayah: 1)));
  });

  test('kirilldan lotinga', () {
    expect(toLatin('Ер ва еттинчи қиёмат'), 'Yer va yettinchi qiyomat');
    expect(toLatin('Аллоҳ раҳмли, Ўзи ғойибни билади'), 'Alloh rahmli, Oʻzi gʻoyibni biladi');
    expect(toLatin('Шайтон ШАЙТОН'), 'Shayton SHAYTON');
    final left = {for (final s in uz) for (final t in s) ...RegExp('[а-яўқғҳё]', caseSensitive: false).allMatches(toLatin(t)).map((m) => m[0])};
    expect(left, isEmpty);
  });

  test('61 ta tarjimaning har birida barcha oyatlar bor', () {
    final index = readJson('assets/translations/index.json');
    expect(index.length, 61);
    for (final code in index.keys) {
      final t = loadTranslation(code);
      expect([for (final s in t) s.length], [for (final s in q.surahs) s.ayahs.length], reason: code);
      expect(t.any((s) => s.any((a) => a.isEmpty)), isFalse, reason: code);
    }
  });

  test('oʻzbekcha kirill matnlarda lotin harfi yoʻq, lotinga qaytarilsa asliga teng', () {
    final lat = readJson('assets/i18n/uz.json');
    readJson('assets/i18n/uz-Cyrl.json').forEach((k, v) {
      expect((v as String).replaceAll('{n}', ''), isNot(matches('[A-Za-z]')), reason: k);
      expect(foldUzbek(v), foldUzbek(lat[k] as String), reason: k);
    });
    for (final s in q.surahs) {
      expect(foldUzbek(s.nameIn('uz-Cyrl')), foldUzbek(s.nameIn('uz')));
    }
    expect([for (final n in [40, 42, 36, 56]) q.surah(n).nameIn('uz-Cyrl')], ['Ғофир', 'Шўро', 'Ёсин', 'Воқеа']);
  });

  test('har bir tilda barcha matnlar va {n} belgilari joyida', () {
    final en = readJson('assets/i18n/en.json');
    for (final code in readJson('assets/i18n/index.json').keys) {
      final t = readJson('assets/i18n/$code.json');
      expect(t.keys.toSet(), en.keys.toSet(), reason: code);
      for (final k in en.keys) {
        expect('{n}'.allMatches(t[k] as String).length, '{n}'.allMatches(en[k] as String).length, reason: '$code $k');
      }
    }
  });

  test('kodda ishlatilgan har bir matn kaliti mavjud', () {
    final en = readJson('assets/i18n/en.json');
    final used = {
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
        for (final m in RegExp(r"\bt\('(\w+)'").allMatches(f.readAsStringSync())) m[1]!,
    };
    expect(used.length, greaterThan(60));
    expect(used.difference(en.keys.toSet()), isEmpty);
  });

  test('qorilar: manzillar va oyat vaqtlari', () {
    expect(reciterById('alafasy').ayahUrl((surah: 2, ayah: 5)), 'https://everyayah.com/data/Alafasy_128kbps/002005.mp3');
    expect(reciterById('alijon').surahUrl(2), 'https://cdn.mp3quran.net/audio/alijon-hamdan/r1/002.mp3');
    expect({for (final r in reciters) r.id}.length, reciters.length);
    final timings = readJson('assets/data/timings.json');
    for (final r in reciters.where((r) => r.timed)) {
      final t = timings[r.id] as List;
      for (final s in q.surahs) {
        final ms = (t[s.number - 1] as List).cast<int>();
        expect(ms.length, s.ayahs.length + 1);
        expect([for (var i = 1; i < ms.length; i++) ms[i] > ms[i - 1]], everyElement(isTrue), reason: '${r.id} ${s.number}');
      }
    }
  });

  group('saqlash va reja', () {
    var now = DateTime(2026, 3, 1, 12);
    late SharedPreferences prefs;
    setUp(() async {
      now = DateTime(2026, 3, 1, 12);
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });
    AppStore open() => AppStore(prefs, clock: () => now);

    test('ketma-ket kunlar va uzilish', () {
      final s = open();
      for (final d in [27, 28]) {
        now = DateTime(2026, 2, d);
        s.logRecitation(ayahs: 10, words: 90, mistakes: []);
      }
      now = DateTime(2026, 3, 1);
      expect(s.streak, 2);
      s.logRecitation(ayahs: 10, words: 90, mistakes: []);
      expect(s.streak, 3);
      now = DateTime(2026, 3, 3);
      expect(s.streak, 0);
    });

    test('takror oraligʻi uzayadi, xato koʻp boʻlsa ertaga qaytadi', () {
      final s = open();
      expect(s.logMemorization(112, 1, 4, words: 15, slips: 0).due, '2026-03-02');
      expect(s.logMemorization(112, 1, 4, words: 15, slips: 0).level, 0, reason: 'muddatidan oldin oshmaydi');
      now = DateTime(2026, 3, 2);
      expect(s.duePortions.length, 1);
      expect(s.logMemorization(112, 1, 4, words: 15, slips: 0).due, '2026-03-05');
      now = DateTime(2026, 3, 5);
      expect(s.logMemorization(112, 1, 4, words: 15, slips: 6).due, '2026-03-06');
      expect(s.portions.single.level, 0);
    });

    test('hammasi qayta ochilganda saqlanib qoladi', () {
      open()
        ..logRecitation(ayahs: 3, words: 20, mistakes: ['2:3:4', '2:3:5'])
        ..logMemorization(2, 1, 5, words: 40, slips: 0)
        ..toggleBookmark(262)
        ..logWriting('ب', 91)
        ..setLastRead(262);
      final s = open();
      expect((s.today.ayahs, s.today.mistakes), (3, 2));
      expect(s.weakAyahs().single.$1, (surah: 2, ayah: 3));
      expect(s.weakAyahs().single.$3, {4, 5});
      expect(s.portions.single.to, 5);
      expect(s.bookmarks, {262});
      expect(s.writing['ب'], 91);
      expect(s.lastRead, 262);
    });
  });
}
