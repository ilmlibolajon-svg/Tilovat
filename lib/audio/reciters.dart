import '../data/quran.dart';

/// Qori. Yozuvlari ikki xil keladi: oyatma-oyat fayllar (everyayah.com) yoki butun sura fayli va
/// `assets/data/timings.json` dagi oyat vaqtlari (mp3quran.net).
class Reciter {
  const Reciter(this.id, this.name, this._path) : timed = false;
  const Reciter.timed(this.id, this.name, this._path) : timed = true;

  final String id, name, _path;
  final bool timed;

  static String _pad(int n) => '$n'.padLeft(3, '0');

  String ayahUrl(AyahRef a) => 'https://everyayah.com/data/$_path/${_pad(a.surah)}${_pad(a.ayah)}.mp3';
  String surahUrl(int surah) => 'https://cdn.mp3quran.net/audio/$_path/${_pad(surah)}.mp3';
}

const reciters = <Reciter>[
  Reciter('alafasy', 'Mishary Rashid Alafasy', 'Alafasy_128kbps'),
  Reciter.timed('alijon', 'Alijon Qori', 'alijon-hamdan/r1'),
  Reciter.timed('ghamdi', 'Saad Al-Ghamdi', 'saad-ghamdi/r1'),
  Reciter.timed('kurdi', 'Raad Al-Kurdi', 'raad-kurdi/r1'),
  Reciter('husary', 'Mahmoud Khalil Al-Husary', 'Husary_128kbps'),
  Reciter('husary-teacher', 'Al-Husary (Muallim)', 'Husary_Muallim_128kbps'),
  Reciter('minshawi', 'Mohamed Siddiq Al-Minshawi', 'Minshawy_Murattal_128kbps'),
  Reciter('abdulbasit', 'Abdul Basit Abdus-Samad', 'Abdul_Basit_Murattal_192kbps'),
  Reciter('sudais', 'Abdurrahman As-Sudais', 'Abdurrahmaan_As-Sudais_192kbps'),
  Reciter('shuraim', 'Saud Ash-Shuraim', 'Saood_ash-Shuraym_128kbps'),
  Reciter('muaiqly', 'Maher Al-Muaiqly', 'MaherAlMuaiqly128kbps'),
  Reciter('ajmi', 'Ahmed Al-Ajmi', 'ahmed_ibn_ali_al_ajamy_128kbps'),
  Reciter('dosari', 'Yasser Ad-Dossari', 'Yasser_Ad-Dussary_128kbps'),
  Reciter('shatri', 'Abu Bakr Ash-Shatri', 'Abu_Bakr_Ash-Shaatree_128kbps'),
  Reciter('juhany', 'Abdullah Awad Al-Juhany', 'Abdullaah_3awwaad_Al-Juhaynee_128kbps'),
  Reciter('ayyub', 'Muhammad Ayyub', 'Muhammad_Ayyoub_128kbps'),
  Reciter('hudhaify', 'Ali Al-Hudhaify', 'Hudhaify_128kbps'),
  Reciter('qatami', 'Nasser Al-Qatami', 'Nasser_Alqatami_128kbps'),
];

Reciter reciterById(String id) => reciters.firstWhere((r) => r.id == id, orElse: () => reciters.first);
