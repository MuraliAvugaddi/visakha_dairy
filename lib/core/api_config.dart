// api_config.dart — THE ONE PLACE to set your server address.
// The Node.js backend runs on Render. No slash at the end.
class ApiConfig {
  // Render (online) — works from any phone, on any network
  static const String serverUrl =
      'https://visakha-dairy-backend-e54q.onrender.com';

  // Your own computer (only for testing on the same Wi-Fi). To use it, put // before the line above
  // and remove the // below:
 // static const String serverUrl = 'http://192.168.31.90:3000';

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
  static const staff = '/staff';
  static const summary = '/reports/summary';
  static const dlToken = '/dl-token';
}
