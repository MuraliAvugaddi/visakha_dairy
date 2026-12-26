// auth_controller.dart — who is logged in. The Gate in main.dart watches `checking` and `loggedIn`.
// When the app opens, the splash screen stays while we check the saved login with the server ("auto login"):
//   * login still good  -> straight to the main screen (with fresh name / place from the server)
//   * login expired (401) -> the login screen
//   * no internet        -> the main screen with the saved details (pull down to refresh later)
import 'dart:async';
import 'package:get/get.dart';
import '../core/api.dart';

class AuthController extends GetxController {
  final loggedIn = false.obs;
  final checking = true.obs; // true while the splash screen is showing
  final status = ''.obs; // small line under the spinner on the splash

  @override
  void onInit() {
    super.onInit();
    Api.onUnauthorized = () {
      Api.logout().then((_) => loggedIn.value = false);
    };
    _start();
  }

  Future<void> _start() async {
    final started = DateTime.now();
    if (Api.token != null) {
      status.value = 'Checking your login...';
      try {
        await Api.refreshMe().timeout(const Duration(seconds: 8));
        loggedIn.value = true;
      } on ApiException catch (e) {
        if (e.status == 401) {
          await Api.logout();
          loggedIn.value = false;
        } else {
          loggedIn.value = true; // server said something else: keep the saved login
        }
      } on TimeoutException {
        loggedIn.value = true; // slow / no internet: open with the saved details
      } catch (_) {
        loggedIn.value = true;
      }
    }
    // keep the splash at least a moment, so it does not just flash
    final left = const Duration(milliseconds: 1300) - DateTime.now().difference(started);
    if (left > Duration.zero) await Future.delayed(left);
    checking.value = false;
  }

  Future<void> login(String username, String password) async {
    await Api.login(username, password);
    loggedIn.value = true;
  }

  Future<void> logout() async {
    await Api.logout();
    loggedIn.value = false;
  }
}
