// auth_controller.dart — who is logged in. The Gate in main.dart watches `loggedIn`.
import 'package:get/get.dart';
import '../core/api.dart';

class AuthController extends GetxController {
  final loggedIn = false.obs;

  @override
  void onInit() {
    super.onInit();
    loggedIn.value = Api.token != null;
    Api.onUnauthorized = () {
      Api.logout().then((_) => loggedIn.value = false);
    };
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
