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
