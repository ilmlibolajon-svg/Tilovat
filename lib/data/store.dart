import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content.dart';
import 'quran.dart';
import 'translit.dart';

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class DayLog {
  DayLog([this.ayahs = 0, this.words = 0, this.mistakes = 0]);
  DayLog.fromJson(List<dynamic> j) : this(j[0] as int, j[1] as int, j[2] as int);

  int ayahs, words, mistakes;
  List<int> toJson() => [ayahs, words, mistakes];
}

/// Yodlangan boʻlak va uning takrorlash jadvali.
class Portion {
  Portion(this.surah, this.from, this.to, this.level, this.due);
  Portion.fromJson(List<dynamic> j) : this(j[0] as int, j[1] as int, j[2] as int, j[3] as int, j[4] as String);

  final int surah, from, to;
  int level;

  /// Keyingi takror kuni, `yyyy-MM-dd`.
  String due;

  List<Object> toJson() => [surah, from, to, level, due];
}

/// Muvaffaqiyatli takrordan keyin keyingi takrorgacha necha kun.
const reviewIntervals = [1, 3, 7, 14, 30, 60, 120];

class AppStore extends ChangeNotifier {
  AppStore(this._prefs, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    fontSize = (j['fontSize'] as num?)?.toDouble() ?? fontSize;
    if (j['reciter'] case final String r) reciter = r;
    language = j['language'] as String? ?? language;
    translationCode = j['translation'] as String?;
    repeat = j['repeat'] as int? ?? repeat;
    latinChoice = j['latin'] as bool?;
    pronunciation = j['pronunciation'] as bool? ?? pronunciation;
    dailyGoal = j['dailyGoal'] as int? ?? dailyGoal;
    theme = j['theme'] as int? ?? theme;
    lastRead = j['lastRead'] as int? ?? lastRead;
    bookmarks.addAll((j['bookmarks'] as List? ?? const []).cast<int>());
    (j['days'] as Map? ?? const {}).forEach((k, v) => days[k as String] = DayLog.fromJson(v as List));
    (j['wordMistakes'] as Map? ?? const {}).forEach((k, v) => wordMistakes[k as String] = v as int);
    (j['writing'] as Map? ?? const {}).forEach((k, v) => writing[k as String] = v as int);
    portions.addAll([for (final p in j['portions'] as List? ?? const []) Portion.fromJson(p as List)]);
  }

  static const _key = 'tilovat.v1';
  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  double fontSize = 30;
  String reciter = 'alafasy';

  /// Boʻsh boʻlsa, telefon tili ishlatiladi.
  String language = '';

  /// `null`: tilga mos odatiy tarjima, boʻsh satr: tarjimasiz.
  String? translationCode;
  int repeat = 1;
  /// Oʻzbekcha tarjima yozuvi. `null`: ilova tilining alifbosi.
  bool? latinChoice;
  bool get latin => latinChoice ?? t.code != 'uz-Cyrl';
  bool pronunciation = false;
  int dailyGoal = 10;

  /// 0: tizim, 1: yorugʻ, 2: tungi.
  int theme = 0;

  /// Oxirgi oʻqilgan oyatning umumiy raqami.
  int lastRead = 1;
  final bookmarks = <int>{};
  final days = <String, DayLog>{};

  /// `sura:oyat:soʻz` → necha marta xato qilingan.
  final wordMistakes = <String, int>{};

  /// Yozuv mashqi: matn → eng yaxshi natija, foizda.
  final writing = <String, int>{};
  final portions = <Portion>[];

  // Hozir koʻrsatilayotgan til va tarjima; saqlanmaydi, `Content.apply` yuklaydi.
  Strings t = Strings.empty;
  String shownTranslation = '';
  List<List<String>>? translation;

  void show(Strings strings, String code, List<List<String>>? text) {
    t = strings;
    shownTranslation = code;
    translation = text;
    notifyListeners();
  }

  /// Oʻzbekcha tarjimalar kirillda saqlanadi, lotinda koʻrsatish mumkin.
  bool get uzbekTranslation => shownTranslation.startsWith('uz');

  String? _part(AyahRef r, int i) {
    // Baʼzi tarjimalarda matndan keyin boʻsh qator bilan ajratilgan izoh bor.
    final parts = translation?[r.surah - 1][r.ayah - 1].split('\n\n');
    if (parts == null || i >= parts.length) return null;
    return latin && uzbekTranslation ? toLatin(parts[i]) : parts[i];
  }

  String? translationOf(AyahRef r) => _part(r, 0);
  String? noteOf(AyahRef r) => _part(r, 1);

  DateTime get now => _clock();
  DateTime _day(int offset) => DateTime(now.year, now.month, now.day + offset);

  DayLog get today => days[dayKey(now)] ?? DayLog();
  double get goalProgress => (today.ayahs / dailyGoal).clamp(0, 1).toDouble();

  /// Ketma-ket maqsad bajarilgan kunlar. Bugun hali bajarilmagan boʻlsa, kecha boʻyicha hisoblanadi.
  int get streak {
    bool met(int offset) => (days[dayKey(_day(offset))]?.ayahs ?? 0) >= dailyGoal;
    var n = met(0) ? 1 : 0;
    for (var i = -1; met(i); i--) {
      n++;
    }
    return n;
  }

  List<(DateTime, DayLog)> lastDays(int n) =>
      [for (var i = n - 1; i >= 0; i--) (_day(-i), days[dayKey(_day(-i))] ?? DayLog())];

  List<Portion> get duePortions {
    final t = dayKey(now);
    return portions.where((p) => p.due.compareTo(t) <= 0).toList()..sort((a, b) => a.due.compareTo(b.due));
  }

  void change(VoidCallback fn) {
    fn();
    _save();
    notifyListeners();
  }

  void setLastRead(int id) {
    if (id == lastRead) return;
    lastRead = id;
    _save();
  }

  void toggleBookmark(int id) => change(() => bookmarks.remove(id) || bookmarks.add(id));

  void logRecitation({required int ayahs, required int words, required Iterable<String> mistakes}) => change(() {
        final d = days.putIfAbsent(dayKey(now), DayLog.new);
        d.ayahs += ayahs;
        d.words += words;
        d.mistakes += mistakes.length;
        for (final m in mistakes) {
          wordMistakes[m] = (wordMistakes[m] ?? 0) + 1;
        }
      });

  /// Yodlash mashqi natijasi. [slips]: xatolar va ochib koʻrilgan soʻzlar soni.
  /// 5% gacha boʻlsa, keyingi takror uzoqroqqa suriladi; koʻp boʻlsa, ertaga qaytadi.
  Portion logMemorization(int surah, int from, int to, {required int words, required int slips}) {
    final good = slips <= words * 0.05;
    late Portion p;
    change(() {
      final old = portions.where((p) => p.surah == surah && p.from == from && p.to == to).firstOrNull;
      if (old == null) {
        p = Portion(surah, from, to, 0, dayKey(_day(1)));
        portions.add(p);
      } else {
        p = old;
        // Muddatidan oldin qayta mashq qilish darajani oshirmaydi.
        final isDue = p.due.compareTo(dayKey(now)) <= 0;
        if (good && !isDue) return;
        p.level = (good ? p.level + 1 : p.level - 1).clamp(0, reviewIntervals.length - 1);
        p.due = dayKey(_day(good ? reviewIntervals[p.level] : 1));
      }
    });
    return p;
  }

  void logWriting(String text, int score) {
    if (score > (writing[text] ?? 0)) change(() => writing[text] = score);
  }

  /// Eng koʻp xato qilingan oyatlar: (oyat, xatolar soni, soʻz raqamlari).
  List<(AyahRef, int, Set<int>)> weakAyahs({int limit = 10}) {
    final by = <AyahRef, (int, Set<int>)>{};
    wordMistakes.forEach((k, n) {
      final [s, a, w] = k.split(':').map(int.parse).toList();
      final r = (surah: s, ayah: a);
      final old = by[r] ?? (0, <int>{});
      by[r] = (old.$1 + n, old.$2..add(w));
    });
    final list = [for (final e in by.entries) (e.key, e.value.$1, e.value.$2)]..sort((a, b) => b.$2.compareTo(a.$2));
    return list.take(limit).toList();
  }

  void _save() => _prefs.setString(
        _key,
        jsonEncode({
          'fontSize': fontSize,
          'reciter': reciter,
          'repeat': repeat,
          'latin': latinChoice,
          'language': language,
          'translation': translationCode,
          'pronunciation': pronunciation,
          'dailyGoal': dailyGoal,
          'theme': theme,
          'lastRead': lastRead,
          'bookmarks': bookmarks.toList(),
          'days': days,
          'wordMistakes': wordMistakes,
          'writing': writing,
          'portions': portions,
        }),
      );
}
