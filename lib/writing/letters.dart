import '../data/translit.dart';

class Letter {
  const Letter(this.char, this.uzbek, this.latin, {this.joins = true});
  final String char, uzbek, latin;

  String nameIn(String language) => switch (language) {
        'uz' => uzbek,
        'uz-Cyrl' => toCyrillic(uzbek),
        _ => latin,
      };

  /// Oʻzidan keyingi harfga ulanadimi.
  final bool joins;

  /// Shakllar: (sarlavha kaliti, matn). `ـ` ulanish joyini koʻrsatadi.
  List<(String, String)> get forms => [
        ('isolated', char),
        if (joins) ('initial', '$charـ'),
        if (joins) ('medial', 'ـ$charـ'),
        ('final', 'ـ$char'),
      ];
}

const letters = [
  Letter('ا', 'Alif', 'Alif', joins: false), Letter('ب', 'Bo', 'Ba'), Letter('ت', 'To', 'Ta'), Letter('ث', 'So', 'Tha'),
  Letter('ج', 'Jim', 'Jim'), Letter('ح', 'Ho', 'Ḥa'), Letter('خ', 'Xo', 'Kha'), Letter('د', 'Dol', 'Dal', joins: false),
  Letter('ذ', 'Zol', 'Dhal', joins: false), Letter('ر', 'Ro', 'Ra', joins: false), Letter('ز', 'Zo', 'Zay', joins: false),
  Letter('س', 'Sin', 'Sin'), Letter('ش', 'Shin', 'Shin'), Letter('ص', 'Sod', 'Ṣad'), Letter('ض', 'Zod', 'Ḍad'), Letter('ط', 'Ito', 'Ṭa'),
  Letter('ظ', 'Izo', 'Ẓa'), Letter('ع', 'Ayn', 'ʿAyn'), Letter('غ', 'Gʻayn', 'Ghayn'), Letter('ف', 'Fo', 'Fa'), Letter('ق', 'Qof', 'Qaf'),
  Letter('ك', 'Kof', 'Kaf'), Letter('ل', 'Lom', 'Lam'), Letter('م', 'Mim', 'Mim'), Letter('ن', 'Nun', 'Nun'), Letter('ه', 'Ha', 'Ha'),
  Letter('و', 'Vov', 'Waw', joins: false), Letter('ي', 'Yo', 'Ya'),
];
