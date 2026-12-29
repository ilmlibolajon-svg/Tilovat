const _map = {
  'а': 'a', 'б': 'b', 'в': 'v', 'г': 'g', 'д': 'd', 'ё': 'yo', 'ж': 'j', 'з': 'z', 'и': 'i', 'й': 'y',
  'к': 'k', 'л': 'l', 'м': 'm', 'н': 'n', 'о': 'o', 'п': 'p', 'р': 'r', 'с': 's', 'т': 't', 'у': 'u',
  'ф': 'f', 'х': 'x', 'ц': 's', 'ч': 'ch', 'ш': 'sh', 'щ': 'sh', 'ъ': 'ʼ', 'ы': 'i', 'ь': '', 'э': 'e',
  'ю': 'yu', 'я': 'ya', 'ў': 'oʻ', 'қ': 'q', 'ғ': 'gʻ', 'ҳ': 'h',
};
const _vowels = 'аеёиоуэюяўъь';

/// Oʻzbek kirill yozuvini lotinga oʻgiradi (faqat koʻrsatish uchun, asl matn oʻzgarmaydi).
String toLatin(String s) {
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    final low = c.toLowerCase();
    final prev = i == 0 ? '' : s[i - 1].toLowerCase();
    final String? r;
    if (low == 'е') {
      final start = !_map.containsKey(prev) && prev != 'е';
      r = start || _vowels.contains(prev) ? 'ye' : 'e';
    } else {
      r = _map[low];
    }
    if (r == null) {
      out.write(c);
    } else if (c == low || r.isEmpty) {
      out.write(r);
    } else {
      final next = i + 1 < s.length ? s[i + 1] : '';
      final allCaps = next.isNotEmpty && next != next.toLowerCase();
      out.write(allCaps ? r.toUpperCase() : r[0].toUpperCase() + r.substring(1));
    }
  }
  return out.toString();
}

const _digraphs = {'oʻ': 'ў', 'gʻ': 'ғ', 'sh': 'ш', 'ch': 'ч', 'yo': 'ё', 'yu': 'ю', 'ya': 'я', 'ye': 'е'};
const _toCyr = {
  'a': 'а', 'b': 'б', 'd': 'д', 'f': 'ф', 'g': 'г', 'h': 'ҳ', 'i': 'и', 'j': 'ж', 'k': 'к', 'l': 'л', 'm': 'м',
  'n': 'н', 'o': 'о', 'p': 'п', 'q': 'қ', 'r': 'р', 's': 'с', 't': 'т', 'u': 'у', 'v': 'в', 'x': 'х', 'y': 'й',
  'z': 'з', 'ʼ': 'ъ',
};

/// Sura va harf nomlari kabi qisqa oʻzbekcha matnni kirillga oʻgiradi.
String toCyrillic(String s) {
  final out = StringBuffer();
  for (var i = 0; i < s.length;) {
    final c = s[i], low = c.toLowerCase();
    final two = i + 1 < s.length ? s.substring(i, i + 2).toLowerCase() : '';
    var n = 1;
    String r;
    if (_digraphs[two] case final d? when !(two == 'yo' && s.startsWith('ʻ', i + 2))) {
      r = d;
      n = 2;
    } else if (low == 'e') {
      final prev = i == 0 ? '' : s[i - 1].toLowerCase();
      r = _toCyr.containsKey(prev) && !'aiou'.contains(prev) ? 'е' : 'э';
    } else {
      r = _toCyr[low] ?? low;
    }
    out.write(c == low ? r : r.toUpperCase());
    i += n;
  }
  return out.toString();
}

final _latinJunk = RegExp("[ʻʼ‘’'`]");

/// Qidiruv uchun: ikkala yozuv ham, tutuq belgilari ham farqsiz.
String foldUzbek(String s) => toLatin(s).toLowerCase().replaceAll(_latinJunk, '');

final _notLetter = RegExp('[^\u0621-\u063a\u0641-\u064a ]');

/// Qidiruv uchun: harakatsiz arabcha. Kichik alif (U+0670) alif oʻrnida oʻqiladi, shuning uchun
/// alif umuman hisobga olinmaydi: «العالمين» ham, «ٱلْعَـٰلَمِينَ» ham topiladi.
String foldArabic(String s) => s
    .replaceAll(RegExp('[ٱأإآاء]'), '')
    .replaceAll(RegExp('[ىئ]'), 'ي')
    .replaceAll('ؤ', 'و')
    .replaceAll('ة', 'ه')
    .replaceAll(_notLetter, '');
