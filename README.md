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

Ovoz modeli, 60 tildagi 61 ta tarjima va 32 tildagi ilova matnlari (oʻzbekcha lotin va kirillda) ilova ichida keladi: tilovatni kuzatish internetsiz, serversiz ishlaydi. Faqat qori ovozi birinchi marta internetdan olinadi va telefonda saqlanadi (butun sura fayli 5 daqiqadan uzun boʻlsa, saqlanmay oqim bilan eshittiriladi).

## Yangi til qoʻshish

`assets/i18n/en.json` ni `<kod>.json` nomi bilan koʻchirib tarjima qiling, `{n}` belgisini saqlang va til nomini `assets/i18n/index.json` ga yozing. `flutter test` yetishmagan matnlarni va kichik ekranga sigʻmagan joylarni koʻrsatadi. Oʻzbekchadan boshqa tillar ona tilida soʻzlovchi tomonidan hali koʻrib chiqilmagan.

## Yangi qori qoʻshish

`lib/audio/reciters.dart` ga qoʻshiladi. EveryAyah qorilariga papka nomi yetarli; butun sura fayllari uchun (`Reciter.timed`) `assets/data/timings.json` ga oyat vaqtlari ham kerak.

## Tuzilishi

| Joy | Vazifasi |
|---|---|
| `lib/data/` | Qurʼon matni, qidiruv, kirill→lotin, saqlash, takrorlash jadvali |
| `lib/audio/` | Qorilar, yuklab saqlash, oyatma-oyat eshittirish |
| `lib/recitation/engine.dart` | `tilawa_sdk` bilan yagona bogʻlanish nuqtasi. Boshqa modelga oʻtilsa, faqat shu fayl oʻzgaradi |
| `lib/recitation/model_files.dart` | Ilova ichidagi modelni SDK oʻqiy oladigan joyga chiqarish |
| `lib/recitation/controller.dart` | Model hodisalari → soʻz holatlari |
| `lib/writing/trace.dart` | Xira harf ustidan yozishni baholash |
| `lib/ui/` | Ekranlar |

`assets/data/quran.json` dagi soʻz chegaralari modelning `ref-v3` maʼlumotnomasi bilan bir xil boʻlishi shart: model soʻzlarni raqami bilan qaytaradi. Matnni alohida almashtirmang.

## Manbalar va litsenziyalar

Ilova kodi MIT litsenziyasida (`LICENSE`). Quyidagi materiallar unga kirmaydi, ularning oʻz shartlari bor:

- Qurʼon matni: Tanzil Uthmani (Tilawa `ref-v3` orqali)
- Tarjimalar: har birining muallifi va manbasi `assets/translations/index.json` da
- Qori yozuvlari va oyat vaqtlari: EveryAyah.com, MP3Quran.net
- Sura nomlarining lotincha yozilishi: `quran-json`
- Pora/bet chegaralari: `quran-meta` (MIT)
- Ovoz modeli: Tilawa v3 lite va v5 (MIT, `assets/tilawa/NOTICE.md`). Telemetriyasi oʻchirilgan
- Shriftlar: Amiri Quran, Onest (OFL)

## Doʻkonga chiqarishdan oldin

- Release imzo kaliti (`android/app/build.gradle.kts` hozir debug kalit ishlatadi) va ilova belgisi
- Ilova identifikatori: `uz.tilovat.tilovat`
- Tarjima va qori yozuvlaridan foydalanish shartlarini tasdiqlash
- Sura nomlari va tarjimalarni bilimdon kishi, ilova matnlarini har tilda ona tilida soʻzlovchi koʻrib chiqishi
