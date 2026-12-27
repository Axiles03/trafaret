import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fonts ship with the app; register their licenses for the licenses page.
  LicenseRegistry.addLicense(() async* {
    final dseg = await rootBundle.loadString('assets/fonts/DSEG-LICENSE.txt');
    yield LicenseEntryWithLineBreaks(['DSEG7 font'], dseg);
    final ofl = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks([
      'Archivo Black',
      'Russo One',
      'Bungee',
      'Oswald',
      'Outfit',
      'Orbitron',
    ], ofl);
  });

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // The editor is a portrait UI; the full-screen display rotates on demand.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final prefs = await SharedPreferences.getInstance();
  runApp(TrafaretApp(prefs: prefs));
}
