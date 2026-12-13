import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(
      const [DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final prefs = await SharedPreferences.getInstance();
  final localeTag =
      Intl.canonicalizedLocale(ui.PlatformDispatcher.instance.locale.toString());
  try {
    await initializeDateFormatting();
  } catch (_) {
    // Date grouping falls back to the default locale.
  }
  runApp(AlannahApp(prefs: prefs, localeTag: localeTag));
}
