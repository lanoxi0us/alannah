import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/history_repository.dart';
import 'data/settings_repository.dart';
import 'logic/calculator_controller.dart';
import 'logic/number_formatter.dart';
import 'logic/settings_controller.dart';
import 'screens/calculator_screen.dart';
import 'theme/app_theme.dart';

class AlannahApp extends StatelessWidget {
  const AlannahApp({super.key, required this.prefs, this.localeTag});

  final SharedPreferences prefs;
  final String? localeTag;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsController>(
          create: (_) => SettingsController(SettingsRepository(prefs)),
        ),
        ChangeNotifierProvider<CalculatorController>(
          create: (_) => CalculatorController(
            history: HistoryRepository(prefs),
            formatter: NumberFormatter(localeTag),
          ),
        ),
      ],
      child: Consumer<SettingsController>(
        builder: (context, settings, _) => MaterialApp(
          title: 'Alannah',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.themeMode,
          themeAnimationDuration: const Duration(milliseconds: 250),
          themeAnimationCurve: Curves.easeOutCubic,
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const CalculatorScreen(),
        ),
      ),
    );
  }
}
