import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'audio/player.dart';
import 'data/content.dart';
import 'data/quran.dart';
import 'data/store.dart';
import 'recitation/engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Amiri Quran'], await rootBundle.loadString('assets/fonts/AmiriQuran-OFL.txt'));
    yield LicenseEntryWithLineBreaks(['Onest'], await rootBundle.loadString('assets/fonts/Onest-OFL.txt'));
    yield LicenseEntryWithLineBreaks(['Tilawa'], await rootBundle.loadString('assets/tilawa/LICENSE'));
    yield LicenseEntryWithLineBreaks(['Tilawa'], await rootBundle.loadString('assets/tilawa/NOTICE.md'));
  });
  final (content, quran, prefs) = await (Content.load(), Quran.load(), SharedPreferences.getInstance()).wait;
  final store = AppStore(prefs);
  await content.apply(store, PlatformDispatcher.instance.locales);
  runApp(TilovatApp(content: content, quran: quran, store: store, engine: TilawaEngine(), player: AyahPlayer()));
}
