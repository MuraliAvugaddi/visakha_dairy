// api.dart — talks to the Node.js server.
// Every call sends "Authorization: Bearer <token>". A wrong/expired token (401) sends the user back to login.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';
import 'util.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  ApiException(this.message, [this.status]);
  @override
  String toString() => message;
}

class Api {
  static String? token;
  static Map<String, dynamic> user = {};
  static void Function()? onUnauthorized;

  static String get role => str(user['role']);
  static String get userId => str(user['id']);
  static bool get isBuyer => role == 'buyer';
  static bool get isBoss => role != 'buyer'; // everybody above the village buyer

  static Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('token');
    final u = p.getString('user');
    if (u != null) {
      try {
        user = asMap(jsonDecode(u));
      } catch (_) {}
    }
    if (user.isEmpty) token = null;
    debugPrint('Visakha Dairy API = ${ApiConfig.baseUrl}');
  }

  static Future<void> _saveUser(Map<String, dynamic> u) async {
    user = u;
    final p = await SharedPreferences.getInstance();
    await p.setString('user', jsonEncode(u));
  }

  static Future<void> login(String username, String password) async {
    final r = asMap(await post(Endpoints.login, {'username': username, 'password': password}));
    token = str(r['token']);
    final p = await SharedPreferences.getInstance();
    await p.setString('token', token!);
    await _saveUser(asMap(r['user']));
  }

  /// Asks the server who we are (checks the saved login) and keeps the fresh details.
  static Future<void> refreshMe() async {
    final u = asMap(await get(Endpoints.me));
    if (u.isNotEmpty) await _saveUser(u);
  }

  static Future<void> logout() async {
    token = null;
    user = {};
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('user');
  }

  static Map<String, String> get _headers => {'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'};

  static Future<dynamic> _send(String method, String path, Object? body, Map<String, String>? query) async {
    var uri = Uri.parse('${ApiConfig.baseUrl}$path');
    if (query != null && query.isNotEmpty) uri = uri.replace(queryParameters: query);
    http.Response r;
    try {
      final enc = body == null ? null : jsonEncode(body);
      switch (method) {
        case 'POST':
          r = await http.post(uri, headers: _headers, body: enc ?? '{}');
          break;
        case 'PUT':
          r = await http.put(uri, headers: _headers, body: enc ?? '{}');
          break;
        case 'DELETE':
          r = await http.delete(uri, headers: _headers);
          break;
        default:
          r = await http.get(uri, headers: _headers);
      }
    } catch (_) {
      throw ApiException('Cannot reach the server. Check the internet and try again.');
    }
    dynamic data;
    try {
      data = r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {}
    if (r.statusCode == 401 && path != Endpoints.login) {
      onUnauthorized?.call();
      throw ApiException('Please login again', 401);
    }
    if (r.statusCode >= 400) {
      final msg = data is Map && data['error'] != null ? data['error'].toString() : 'Something went wrong (${r.statusCode})';
      throw ApiException(msg, r.statusCode);
    }
    return data;
  }

  static Future<dynamic> get(String path, {Map<String, String>? query}) => _send('GET', path, null, query);
  static Future<dynamic> post(String path, [Object? body]) => _send('POST', path, body, null);
  static Future<dynamic> put(String path, [Object? body]) => _send('PUT', path, body, null);
  static Future<dynamic> delete(String path) => _send('DELETE', path, null, null);
  static Future<List<Map<String, dynamic>>> getList(String path, {Map<String, String>? query}) async => asList(await get(path, query: query));
  static Future<Map<String, dynamic>> getMap(String path, {Map<String, String>? query}) async => asMap(await get(path, query: query));

  // ---- photos ----
  static final Map<String, Uint8List> _photoCache = {};

  static Future<Uint8List?> photo(String photoId) async {
    if (photoId.isEmpty) return null;
    final hit = _photoCache[photoId];
    if (hit != null) return hit;
    try {
      final r = await http.get(Uri.parse('${ApiConfig.baseUrl}/photos/$photoId'), headers: {if (token != null) 'Authorization': 'Bearer $token'});
      if (r.statusCode != 200) return null;
      _photoCache[photoId] = r.bodyBytes;
      return r.bodyBytes;
    } catch (_) {
      return null;
    }
  }

  static Future<void> uploadPhoto(String farmerId, Uint8List bytes, String mime, {String kind = 'farmers'}) async {
    http.Response r;
    try {
      r = await http.post(Uri.parse('${ApiConfig.baseUrl}/$kind/$farmerId/photo'), headers: {'Content-Type': mime, if (token != null) 'Authorization': 'Bearer $token'}, body: bytes);
    } catch (_) {
      throw ApiException('Cannot reach the server. Check the internet and try again.');
    }
    if (r.statusCode >= 400) {
      var msg = 'Photo could not be saved (${r.statusCode})';
      try {
        msg = asMap(jsonDecode(r.body))['error']?.toString() ?? msg;
      } catch (_) {}
      throw ApiException(msg, r.statusCode);
    }
  }

  /// Gives a 3-minute link for a download (card PDF or Excel). The link works only for that one file.
  static Future<String> downloadLink(String path, [Map<String, String>? query]) async {
    final r = asMap(await post(Endpoints.dlToken, {'path': path, 'query': query ?? {}}));
    return str(r['url']);
  }
}
