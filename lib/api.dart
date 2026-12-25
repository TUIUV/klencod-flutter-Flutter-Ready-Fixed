import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// عميل API مشترك مع الموقع (نفس القواعد: Bearer token + CSRF للويب فقط).
class Api {
  Api._();
  static final Api I = Api._();

  static const String kDefaultBase =
      String.fromEnvironment('API_BASE', defaultValue: 'https://YOUR-SITE/api/index.php');

  String base = kDefaultBase;
  String? token;
  String? csrf;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    base = p.getString('api_base') ?? kDefaultBase;
    token = p.getString('auth_token');
  }

  Future<void> setBase(String v) async {
    base = v.trim();
    final p = await SharedPreferences.getInstance();
    await p.setString('api_base', base);
  }

  Future<void> setToken(String? t) async {
    token = t;
    final p = await SharedPreferences.getInstance();
    if (t == null) {
      await p.remove('auth_token');
    } else {
      await p.setString('auth_token', t);
    }
  }

  /// رابط ملف نسبي (uploads/…) مُسبوق بعنوان الموقع الأساسي
  String fileUrl(String path) {
    if (path.isEmpty) return path;
    if (path.startsWith('http')) return path;
    final root = base.replaceAll(RegExp(r'api/index\.php.*$'), '');
    return '$root$path';
  }

  Uri _uri(String route, [Map<String, String>? qs]) {
    final sep = base.contains('?') ? '&' : '?';
    final q = qs == null ? '' : Uri(queryParameters: qs).query;
    final url = q.isEmpty ? '$base${sep}r=$route' : '$base${sep}r=$route&$q';
    return Uri.parse(url);
  }

  Future<Map<String, dynamic>> get(String route, [Map<String, String>? qs]) =>
      _req('GET', route, qs: qs);

  Future<Map<String, dynamic>> post(String route, Map<String, dynamic> body) =>
      _req('POST', route, body: body);

  Future<Map<String, dynamic>> _req(
    String method,
    String route, {
    Map<String, String>? qs,
    Map<String, dynamic>? body,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    if (method != 'GET' && csrf != null) headers['X-CSRF-Token'] = csrf!;
    if (body != null) headers['Content-Type'] = 'application/json';

    final uri = _uri(route, qs);
    final http.Response res;
    switch (method) {
      case 'GET':
        res = await http.get(uri, headers: headers).timeout(const Duration(seconds: 30));
        break;
      default:
        res = await http
            .post(uri, headers: headers, body: jsonEncode(body))
            .timeout(const Duration(seconds: 60));
        break;
    }

    Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('استجابة غير صالحة من الخادم (${res.statusCode})');
    }
    if (data['csrf'] != null) csrf = data['csrf'];
    if (data['ok'] == true) {
      return data;
    }
    final code = res.statusCode;
    if (code == 401) await setToken(null);
    throw ApiException((data['error'] ?? 'خطأ غير معروف') as String, status: code);
  }
}

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, {this.status = 0});
  @override
  String toString() => message;
}
