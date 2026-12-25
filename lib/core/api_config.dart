// api_config.dart — THE ONE PLACE to set your server address.
// After you host the Node.js backend (for example on Render), put its address here. No slash at the end.
class ApiConfig {
  //static const String serverUrl = 'https://YOUR-BACKEND-NAME.onrender.com';
  static const String serverUrl = 'http://10.160.90.33:3000';
  static String get baseUrl => '$serverUrl/api';
}

class Endpoints {
  static const login = '/auth/login';
  static const me = '/me';
  static const password = '/auth/password';
  static const units = '/units';
  static const bccs = '/bccs';
  static const villages = '/villages';
  static const users = '/users';
  static const farmers = '/farmers';
  static const requests = '/requests';
  static const summary = '/reports/summary';
  static const dlToken = '/dl-token';
}
