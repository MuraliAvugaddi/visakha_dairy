// main.dart — starts the app (GetX). Login screen when logged out, the main screen when logged in.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'controllers/auth_controller.dart';
import 'core/api.dart';
import 'core/i18n.dart';
import 'core/theme.dart';
import 'screens/login_screen.dart';
import 'screens/shell.dart';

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
      title: 'Visakha Dairy',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: const Locale('en', 'US'),
      supportedLocales: const [Locale('en', 'US'), Locale('te', 'IN')],
      home: const Gate(),
    );
  }
}

class Gate extends StatelessWidget {
  const Gate({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    return Obx(() => auth.loggedIn.value ? const Shell() : const LoginScreen());
  }
}
