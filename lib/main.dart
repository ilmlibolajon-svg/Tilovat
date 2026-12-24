import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'audio/player.dart';
import 'data/quran.dart';
import 'data/store.dart';
import 'recitation/engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Amiri Quran'], await rootBundle.loadString('assets/fonts/AmiriQuran-OFL.txt'));
    yield LicenseEntryWithLineBreaks(['Onest'], await rootBundle.loadString('assets/fonts/Onest-OFL.txt'));
  });
  final (quran, prefs) = await (Quran.load(), SharedPreferences.getInstance()).wait;
  runApp(TilovatApp(quran: quran, store: AppStore(prefs), engine: TilawaEngine(), player: AyahPlayer()));
}
