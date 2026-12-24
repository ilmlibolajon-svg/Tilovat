# Tilovat

Qurʼon tilovatini tinglab, xatolarni koʻrsatadigan, yodlashga va arab yozuvini oʻrganishga yordam beradigan Flutter ilovasi (Android, iOS).

## Ishga tushirish

Flutter 3.50+ kerak.

```bash
flutter pub get
flutter run                          # ulangan telefonda
flutter build apk --split-per-abi    # Android
flutter build ipa                    # iOS, faqat Mac va Xcode bilan
flutter test
```

Ovoz modeli (25 MB) va uning maʼlumotnomasi (8,5 MB) birinchi tilovatda `tilawa.dev` dan bir marta yuklanadi, keyin internetsiz ishlaydi. Qori ovozi `everyayah.com` dan onlayn keladi.

## Tuzilishi

| Joy | Vazifasi |
|---|---|
| `lib/data/` | Qurʼon matni, qidiruv, kirill→lotin, saqlash, takrorlash jadvali |
| `lib/recitation/engine.dart` | `tilawa_sdk` bilan yagona bogʻlanish nuqtasi. Boshqa modelga oʻtilsa, faqat shu fayl oʻzgaradi |
| `lib/recitation/controller.dart` | Model hodisalari → soʻz holatlari |
| `lib/writing/trace.dart` | Xira harf ustidan yozishni baholash |
| `lib/ui/` | Ekranlar |

`assets/data/quran.json` dagi soʻz chegaralari modelning `ref-v3` maʼlumotnomasi bilan bir xil boʻlishi shart: model soʻzlarni raqami bilan qaytaradi. Matnni alohida almashtirmang.

## Manbalar va litsenziyalar

Ilova kodi MIT litsenziyasida (`LICENSE`). Quyidagi materiallar unga kirmaydi, ularning oʻz shartlari bor:

- Qurʼon matni: Tanzil Uthmani (Tilawa `ref-v3` orqali)
- Tarjima: Alouddin Mansur, QuranEnc.com
- Pora/bet chegaralari: `quran-meta` (MIT)
- Ovoz modeli: Tilawa (MIT). Telemetriyasi oʻchirilgan
- Shriftlar: Amiri Quran, Onest (OFL)

## Doʻkonga chiqarishdan oldin

- Release imzo kaliti (`android/app/build.gradle.kts` hozir debug kalit ishlatadi) va ilova belgisi
- Ilova identifikatori: `uz.tilovat.tilovat`
- Tarjima va qori yozuvlaridan foydalanish shartlarini tasdiqlash
- Sura nomlari va tarjimani bilimdon kishi koʻrib chiqishi
