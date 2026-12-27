import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

class Api {
  /// The stored token, ready to put in a header.
  ///
  /// On web the value can come back JSON-quoted (\"eyJ...\"), and a quoted
  /// token makes every Authorization header invalid - which looks exactly like
  /// being logged out. Strip the quotes here so no caller has to know.
  static Future<String?> token() async {
    final raw = (await SharedPreferences.getInstance()).getString('token');
    if (raw == null) return null;
    var value = raw.trim();
    if (value.length > 1 && value.startsWith('"') && value.endsWith('"')) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is String) value = decoded;
      } catch (_) {
        value = value.substring(1, value.length - 1);
      }
    } else if (value.length > 1 && value.startsWith("'") && value.endsWith("'")) {
      value = value.substring(1, value.length - 1);
    }
    value = value.trim();
    return value.isEmpty ? null : value;
  }

  static Future<dynamic> request(String path, {String method = 'GET', Map<String, dynamic>? body, bool auth = false}) async {
    final headers = {'Content-Type': 'application/json'};
    if (auth) {
      final t = await token();
      if (t != null) headers['Authorization'] = 'Bearer $t';
    }
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
    late http.Response response;
    switch (method.toUpperCase()) {
      case 'POST':
        response = await http.post(uri, headers: headers, body: jsonEncode(body ?? {}));
        break;
      case 'PATCH':
        response = await http.patch(uri, headers: headers, body: jsonEncode(body ?? {}));
        break;
      case 'PUT':
        response = await http.put(uri, headers: headers, body: jsonEncode(body ?? {}));
        break;
      case 'DELETE':
        response = await http.delete(uri, headers: headers, body: body == null ? null : jsonEncode(body));
        break;
      default:
        response = await http.get(uri, headers: headers);
    }
    final data = response.body.isEmpty ? {} : jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data is Map ? (data['error'] ?? 'Request failed') : 'Request failed');
    }
    return data;
  }

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }
}
