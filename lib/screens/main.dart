// main.dart — starts the app (GetX). Splash while the saved login is checked, then Login or the main screen.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:visakha_dairy/controllers/auth_controller.dart';
import 'package:visakha_dairy/core/api.dart';
import 'package:visakha_dairy/core/i18n.dart';
import 'package:visakha_dairy/core/theme.dart';
import 'package:visakha_dairy/screens/login_screen.dart';
import 'package:visakha_dairy/screens/shell.dart';
import 'package:visakha_dairy/screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.init(); // loads the saved login
  final lang = await loadLanguage(); // Telugu by default
  Get.put(AuthController(), permanent: true);
  runApp(VisakhaDairyApp(lang));
}

class VisakhaDairyApp extends StatelessWidget {
  final Locale locale;
  const VisakhaDairyApp(this.locale, {super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Sukhibhava Card · Visakha Dairy',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      translations: AppTranslations(), // our own words (i18n.dart)
      locale: locale,
      fallbackLocale: const Locale('en', 'US'),
      supportedLocales: const [Locale('en', 'US'), Locale('te', 'IN')],
      // Flutter's own words for text boxes (Copy / Paste), the date picker, "Back" etc.
      // Without these, every text box crashes when the app is in Telugu.
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const Gate(),
    );
  }
}

class Gate extends StatelessWidget {
  const Gate({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    return Obx(() {
      // 1. splash (logo + names) while the saved login is checked
      if (auth.checking.value) return SplashScreen(message: auth.status.value);
      // 2. the main screen or the login screen, with a soft fade between them
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: auth.loggedIn.value ? const Shell(key: ValueKey('shell')) : const LoginScreen(key: ValueKey('login')),
      );
    });
  }
}