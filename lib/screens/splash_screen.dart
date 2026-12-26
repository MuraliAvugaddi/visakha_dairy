// splash_screen.dart — the first thing you see when the app opens.
// Same white screen + logo as the phone's own splash (android/ios), then the names appear under it
// while the app checks the saved login with the server ("auto login").
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../core/theme.dart';

class SplashScreen extends StatelessWidget {
  final String message;
  const SplashScreen({super.key, this.message = ''});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.white),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(children: [
          // the logo sits exactly where the phone's splash put it, so nothing jumps
          Center(child: Image.asset('assets/logo_round.png', width: 150, height: 150)),
          Align(
            alignment: const Alignment(0, 0.46),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOut,
              builder: (context, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 10 * (1 - t)), child: child)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Visakha Dairy'.tr, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Brand.blue)),
                const SizedBox(height: 2),
                Text('Sukhibhava Card'.tr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Brand.green)),
              ]),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 36),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.6, color: Brand.blue)),
                  if (message.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(message.tr, style: const TextStyle(fontSize: 14, color: Brand.muted)),
                  ],
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
