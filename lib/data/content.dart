import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'store.dart';

/// Ilova matnlari. Har bir til `assets/i18n/<kod>.json` faylida; yetishmagan kalit inglizchadan olinadi.
class Strings {
  const Strings(this.code, this._own, this._english);
  static const empty = Strings('en', {}, {});

  final String code;
  final Map<String, String> _own, _english;

  String call(String key, [Object? n]) {
    final s = _own[key] ?? _english[key] ?? key;
    return n == null ? s : s.replaceAll('{n}', '$n');
  }
}

typedef TranslationInfo = ({String name, String author, String source});

/// Ilova bilan birga keladigan tillar va Qurʼon tarjimalari. Hammasi internetsiz ochiladi.
class Content {
  Content._(this.languages, this.translations, this._english);

  final Map<String, String> languages;
  final Map<String, TranslationInfo> translations;
  final Map<String, String> _english;

  static Future<Map<String, dynamic>> _json(String path) async =>
      jsonDecode(await rootBundle.loadString(path)) as Map<String, dynamic>;

  static Future<Content> load() async {
    final (names, tr, en) = await (
      _json('assets/i18n/index.json'),
      _json('assets/translations/index.json'),
      _json('assets/i18n/en.json'),
    ).wait;
    return Content._(
      names.cast(),
      tr.map((k, v) => MapEntry(k, (name: v['name'] as String, author: v['author'] as String, source: v['source'] as String))),
      en.cast(),
    );
  }

  /// Telefon tillaridan ilovada bor birinchisi.
  String systemLanguage(List<Locale> locales) =>
      locales.expand((l) => ['${l.languageCode}-${l.scriptCode}', l.languageCode]).firstWhere(languages.containsKey, orElse: () => 'en');

  static Locale localeOf(String code) {
    final p = code.split('-');
    return Locale.fromSubtags(languageCode: p.first, scriptCode: p.length > 1 ? p[1] : null);
  }

  Future<Strings> strings(String code) async =>
      Strings(code, code == 'en' ? _english : (await _json('assets/i18n/$code.json')).cast(), _english);

  /// Til uchun odatiy tarjima. Arabcha oʻquvchiga tarjima kerak emas.
  String defaultTranslation(String language) => switch (language) {
        'ar' => '',
        'uz' || 'uz-Cyrl' => 'uz-sodiq',
        'tk' => 'tr',
        _ => translations.containsKey(language) ? language : 'en',
      };

  Future<List<List<String>>?> translation(String code) async {
    if (!translations.containsKey(code)) return null;
    final gz = await rootBundle.load('assets/translations/$code.json.gz');
    return compute(_unpack, gz.buffer.asUint8List(gz.offsetInBytes, gz.lengthInBytes));
  }

  /// Saqlangan tanlovlarni (yoki telefon tilini) qoʻllaydi.
  Future<void> apply(AppStore store, List<Locale> system) async {
    final code = languages.containsKey(store.language) ? store.language : systemLanguage(system);
    final tr = store.translationCode ?? defaultTranslation(code);
    final (s, t) = await (strings(code), translation(tr)).wait;
    store.show(s, tr, t);
  }
}

List<List<String>> _unpack(Uint8List gz) => [
      for (final s in jsonDecode(utf8.decode(const GZipDecoder().decodeBytes(gz))) as List) (s as List).cast<String>(),
    ];
