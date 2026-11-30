import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_colors.dart';
import 'core/prefs.dart';
import 'core/strings.dart';
import 'monetization/ad_config.dart';
import 'monetization/ads_manager.dart';
import 'monetization/iap_manager.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await Prefs.init();
  runApp(const ColorRushApp());
  // Ads (UMP consent + ATT + SDK) and IAP init happen after the first frame
  // so a slow network never blocks app startup. Both never throw.
  if (AdConfig.adsEnabled) {
    unawaited(AdsManager.instance.init());
    unawaited(IapManager.instance.init());
  }
}

class ColorRushApp extends StatefulWidget {
  const ColorRushApp({super.key});

  @override
  State<ColorRushApp> createState() => _ColorRushAppState();
}

class _ColorRushAppState extends State<ColorRushApp> {
  String? _language = Prefs.language;

  void _changeLanguage(String? code) {
    setState(() => _language = code);
    unawaited(Prefs.setLanguage(code));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => S.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppColors.theme(Brightness.light),
      darkTheme: AppColors.theme(Brightness.dark),
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      locale: S.supportedLocales.any((l) => l.languageCode == _language)
          ? Locale(_language!)
          : null,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final icons = isDark ? Brightness.light : Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          // Let Android draw edge-to-edge bars; only control icon contrast.
          value: SystemUiOverlayStyle(
            statusBarIconBrightness: icons,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            systemNavigationBarIconBrightness: icons,
          ),
          child: child!,
        );
      },
      home: HomeScreen(language: _language, onLanguageChanged: _changeLanguage),
    );
  }
}
