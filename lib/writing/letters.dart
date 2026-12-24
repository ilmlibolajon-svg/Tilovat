class Letter {
  const Letter(this.char, this.name, {this.joins = true});
  final String char, name;

  /// Oʻzidan keyingi harfga ulanadimi.
  final bool joins;

  /// Shakllar: (sarlavha, matn). `ـ` ulanish joyini koʻrsatadi.
  List<(String, String)> get forms => [
        ('Alohida', char),
        if (joins) ('Soʻz boshida', '$charـ'),
        if (joins) ('Soʻz oʻrtasida', 'ـ$charـ'),
        ('Soʻz oxirida', 'ـ$char'),
      ];
}

const letters = [
  Letter('ا', 'Alif', joins: false), Letter('ب', 'Bo'), Letter('ت', 'To'), Letter('ث', 'So'),
  Letter('ج', 'Jim'), Letter('ح', 'Ho'), Letter('خ', 'Xo'), Letter('د', 'Dol', joins: false),
  Letter('ذ', 'Zol', joins: false), Letter('ر', 'Ro', joins: false), Letter('ز', 'Zo', joins: false),
  Letter('س', 'Sin'), Letter('ش', 'Shin'), Letter('ص', 'Sod'), Letter('ض', 'Zod'), Letter('ط', 'Ito'),
  Letter('ظ', 'Izo'), Letter('ع', 'Ayn'), Letter('غ', 'Gʻayn'), Letter('ف', 'Fo'), Letter('ق', 'Qof'),
  Letter('ك', 'Kof'), Letter('ل', 'Lom'), Letter('م', 'Mim'), Letter('ن', 'Nun'), Letter('ه', 'Ha'),
  Letter('و', 'Vov', joins: false), Letter('ي', 'Yo'),
];
