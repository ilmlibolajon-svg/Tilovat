import 'dart:convert';

import 'package:flutter/services.dart';

import 'surah_names.dart';
import 'translit.dart';

class Surah {
  Surah(this.number, this.arabic, this.meccan, this.firstId, this.ayahs);

  final int number;
  final String arabic;
  final bool meccan;

  /// 1-oyatning Qurʼon boʻyicha umumiy tartib raqami (1–6236).
  final int firstId;

  /// Har bir oyatning soʻzlari. Indekslar tilawa modelining `ref-v3` maʼlumotnomasi bilan bir xil.
  final List<List<String>> ayahs;

  String get name => surahNames[number - 1];
  bool get hasBasmala => number != 1 && number != 9;
  int wordCount(int from, int to) => [for (var a = from; a <= to; a++) ayahs[a - 1].length].fold(0, (a, b) => a + b);
}

typedef AyahRef = ({int surah, int ayah});

class Quran {
  Quran(this.surahs, this.translation, this.juzStarts, this.pageStarts);

  factory Quran.parse(String text, String translation) {
    final j = jsonDecode(text) as Map<String, dynamic>;
    var id = 1;
    final surahs = <Surah>[];
    for (final (i, s) in (j['surahs'] as List).indexed) {
      final ayahs = [for (final v in s['v'] as List) (v as String).split(' ')];
      surahs.add(Surah(i + 1, s['ar'] as String, s['t'] == 'meccan', id, ayahs));
      id += ayahs.length;
    }
    return Quran(
      surahs,
      [for (final s in jsonDecode(translation) as List) (s as List).cast<String>()],
      (j['juz'] as List).cast<int>(),
      (j['page'] as List).cast<int>(),
    );
  }

  static Future<Quran> load() async => Quran.parse(
        await rootBundle.loadString('assets/data/quran.json'),
        await rootBundle.loadString('assets/data/uz_mansour.json'),
      );

  final List<Surah> surahs;
  final List<List<String>> translation;
  final List<int> juzStarts;
  final List<int> pageStarts;

  Surah surah(int n) => surahs[n - 1];
  String translationOf(AyahRef r) => translation[r.surah - 1][r.ayah - 1];
  int idOf(AyahRef r) => surah(r.surah).firstId + r.ayah - 1;

  AyahRef refOf(int id) {
    final s = surahs.lastWhere((s) => s.firstId <= id);
    return (surah: s.number, ayah: id - s.firstId + 1);
  }

  static int _part(List<int> starts, int id) {
    var lo = 0, hi = starts.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      starts[mid] <= id ? lo = mid : hi = mid - 1;
    }
    return lo + 1;
  }

  int juzOf(int id) => _part(juzStarts, id);
  int pageOf(int id) => _part(pageStarts, id);

  late final _uz = [for (final s in translation) for (final t in s) foldUzbek(t)];
  late final _ar = [for (final s in surahs) for (final a in s.ayahs) foldArabic(a.join(' '))];

  List<Surah> findSurahs(String query) {
    final q = foldUzbek(query.trim());
    final n = int.tryParse(q);
    if (n != null) return [if (n >= 1 && n <= 114) surah(n)];
    return [for (final s in surahs) if (foldUzbek(s.name).contains(q) || s.arabic.contains(query.trim())) s];
  }

  /// `2:255`, oʻzbekcha tarjima yoki arabcha matn boʻyicha oyatlar.
  List<AyahRef> findAyahs(String query, {int limit = 60}) {
    final q = query.trim();
    if (RegExp(r'^(\d{1,3})\s*[:.\-]\s*(\d{1,3})$').firstMatch(q) case final m?) {
      final s = int.parse(m[1]!), a = int.parse(m[2]!);
      return [if (s >= 1 && s <= 114 && a >= 1 && a <= surah(s).ayahs.length) (surah: s, ayah: a)];
    }
    final arabic = RegExp('[\u0621-\u064a]').hasMatch(q);
    final needle = arabic ? foldArabic(q) : foldUzbek(q);
    if (needle.length < (arabic ? 2 : 3)) return const [];
    final hay = arabic ? _ar : _uz;
    final out = <AyahRef>[];
    for (var i = 0; i < hay.length && out.length < limit; i++) {
      if (hay[i].contains(needle)) out.add(refOf(i + 1));
    }
    return out;
  }
}

String arabicDigits(int n) => n.toString().split('').map((d) => String.fromCharCode(0x660 + int.parse(d))).join();
