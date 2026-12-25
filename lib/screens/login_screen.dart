// login_screen.dart — username + password. Language can be changed here (Telugu / English).
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';

class LoginController extends GetxController {
  final user = TextEditingController();
  final pass = TextEditingController();
  final busy = false.obs;
  final hide = true.obs;
  final error = RxnString();

  Future<void> submit() async {
    if (busy.value) return;
    if (user.text.trim().isEmpty || pass.text.isEmpty) {
      error.value = 'Enter your username and password';
      return;
    }
    busy.value = true;
    error.value = null;
    try {
      await Get.find<AuthController>().login(user.text.trim(), pass.text);
    } catch (e) {
      error.value = e.toString();
    } finally {
      busy.value = false;
    }
  }

  @override
  void onClose() {
    user.dispose();
    pass.dispose();
    super.onClose();
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final LoginController c;

  @override
  void initState() {
    super.initState();
    c = Get.put(LoginController());
  }

  @override
  void dispose() {
    Get.delete<LoginController>(); // the typed username / password are forgotten after logout
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(children: [
                const LangToggle(),
                const SizedBox(height: 28),
                Container(
                  decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x331E3CB4), blurRadius: 24, offset: Offset(0, 8))]),
                  child: ClipOval(child: Image.asset('assets/logo.png', width: 128, height: 128)),
                ),
                const SizedBox(height: 14),
                Text('Visakha Dairy'.tr, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Brand.blue)),
                const SizedBox(height: 4),
                Text('Farmer manager'.tr, style: const TextStyle(fontSize: 16, color: Brand.muted)),
                const SizedBox(height: 28),
                Panel(
                  padding: const EdgeInsets.all(20),
                  child: Obx(() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        TextField(
                          controller: c.user,
                          autofillHints: const [AutofillHints.username],
                          textInputAction: TextInputAction.next,
                          style: const TextStyle(fontSize: 18),
                          decoration: InputDecoration(labelText: 'Username'.tr, prefixIcon: const Icon(Icons.person_outline)),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: c.pass,
                          obscureText: c.hide.value,
                          autofillHints: const [AutofillHints.password],
                          onSubmitted: (_) => c.submit(),
                          style: const TextStyle(fontSize: 18),
                          decoration: InputDecoration(
                            labelText: 'Password'.tr,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(icon: Icon(c.hide.value ? Icons.visibility_off : Icons.visibility), onPressed: () => c.hide.value = !c.hide.value),
                          ),
                        ),
                        if (c.error.value != null) ...[
                          const SizedBox(height: 12),
                          Text(c.error.value!.tr, style: const TextStyle(color: Brand.red, fontSize: 15, fontWeight: FontWeight.w600)),
                        ],
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: c.busy.value ? null : c.submit,
                          child: c.busy.value ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : Text('Login'.tr),
                        ),
                      ])),
                ),
                const SizedBox(height: 16),
                Text('Ask your supervisor if you forgot the password.'.tr, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
