// login_screen.dart — username + password. Language can be changed here (Telugu / English).
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../core/theme.dart';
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
      backgroundColor: Brand.bg,
      body: LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 900;
        final form = _form();
        if (!wide) {
          // phone: logo + name + "Sukhibhava Card" on top, the form under it
          return SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Align(alignment: Alignment.centerRight, child: LangToggle()),
                    const SizedBox(height: 18),
                    Center(child: ClipOval(child: Image.asset('assets/logo.png', width: 104, height: 104))),
                    const SizedBox(height: 12),
                    Text('Visakha Dairy'.tr, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Brand.blue)),
                    const SizedBox(height: 2),
                    Text('Sukhibhava Card'.tr, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.green)),
                    const SizedBox(height: 22),
                    form,
                  ]),
                ),
              ),
            ),
          );
        }
        // computer: blue side with the logo, name, "Sukhibhava Card" and a sample card; the form on the right
        return Row(children: [
          Expanded(
            child: Container(
              color: Brand.blueDark,
              padding: const EdgeInsets.all(40),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      ClipOval(child: Image.asset('assets/logo.png', width: 72, height: 72)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Visakha Dairy'.tr, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white)),
                          Text('Sukhibhava Card'.tr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF9BE3A8))),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    Text(
                      'Every milk farmer gets a Sukhibhava card with his family photo and PD number.'.tr,
                      style: const TextStyle(fontSize: 15, height: 1.45, color: Color(0xFFC9D2F2)),
                    ),
                    const SizedBox(height: 28),
                    const _SampleCard(),
                  ]),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 520,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(40),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Align(alignment: Alignment.centerRight, child: LangToggle()),
                    const SizedBox(height: 28),
                    form,
                  ]),
                ),
              ),
            ),
          ),
        ]);
      }),
    );
  }

  Widget _form() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Login'.tr, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Brand.ink)),
        const SizedBox(height: 4),
        Text('Use the username and password your supervisor gave you.'.tr, style: const TextStyle(fontSize: 14, color: Brand.muted)),
        const SizedBox(height: 18),
        Obx(() => AutofillGroup(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Username'.tr, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Brand.ink)),
                const SizedBox(height: 6),
                TextField(
                  controller: c.user,
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(fontSize: 17),
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline)),
                ),
                const SizedBox(height: 14),
                Text('Password'.tr, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Brand.ink)),
                const SizedBox(height: 6),
                TextField(
                  controller: c.pass,
                  obscureText: c.hide.value,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => c.submit(),
                  style: const TextStyle(fontSize: 17),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: (c.hide.value ? 'Show password' : 'Hide password').tr,
                      icon: Icon(c.hide.value ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => c.hide.value = !c.hide.value,
                    ),
                  ),
                ),
                if (c.error.value != null)
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(color: Brand.red.withAlpha(18), borderRadius: BorderRadius.circular(8), border: const Border(left: BorderSide(color: Brand.red, width: 3))),
                    child: Text(c.error.value!.tr, style: const TextStyle(color: Brand.red, fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: c.busy.value ? null : c.submit,
                  child: c.busy.value ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : Text('Login'.tr),
                ),
              ]),
            )),
        const SizedBox(height: 16),
        Text('Ask your supervisor if you forgot the password.'.tr, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted, fontSize: 14)),
      ]);
}

/// A sample Sukhibhava card (only a picture — no real farmer): green frame, logo, title, photo box, PD number, barcode.
class _SampleCard extends StatelessWidget {
  const _SampleCard();
  @override
  Widget build(BuildContext context) {
    const bars = [2, 1, 3, 1, 1, 2, 3, 1, 2, 1, 3, 2, 1, 1, 2, 3, 1, 2, 2, 1, 3, 1, 2, 1, 1, 3, 2, 1, 2, 3, 1, 1, 2, 1, 3, 2];
    return Container(
      width: 340,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Brand.green, width: 3)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          ClipOval(child: Image.asset('assets/logo.png', width: 30, height: 30)),
          const SizedBox(width: 8),
          Expanded(child: Text('Sukhibhava Card · Visakha Dairy'.tr, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Brand.blue))),
        ]),
        const Divider(color: Color(0xFF9CC3E6), thickness: 2, height: 14),
        Container(
          height: 150,
          decoration: BoxDecoration(color: Brand.blue.withAlpha(16), borderRadius: BorderRadius.circular(8)),
          child: Icon(Icons.family_restroom, size: 64, color: Brand.blue.withAlpha(120)),
        ),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          const Text('PD 6 7 200 001', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Brand.blue)),
          const SizedBox(width: 12),
          Text('${'Village'.tr}: …', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Brand.green)),
        ]),
        const SizedBox(height: 8),
        SizedBox(
          height: 26,
          child: Row(children: [
            for (var i = 0; i < bars.length; i++) Expanded(flex: bars[i], child: Container(margin: const EdgeInsets.symmetric(horizontal: 0.7), color: i % 5 == 4 ? Colors.white : Brand.ink)),
          ]),
        ),
      ]),
    );
  }
}
