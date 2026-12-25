import 'package:flutter/foundation.dart';
import 'api.dart';

/// حالة التطبيق العامة — حساب المستخدم والصفحة الرئيسية والإشعارات.
class AppState extends ChangeNotifier {
  static final AppState I = AppState._();
  AppState._();

  Map<String, dynamic>? user;
  Map<String, dynamic>? home;
  List<Map<String, dynamic>> notifications = [];
  bool ready = false;

  bool get isAuthed => user != null;
  bool get isStaff => user != null && (user!['role'] == 'owner' || user!['role'] == 'mod');

  Future<void> boot() async {
    await Api.I.load();
    try {
      final r = await Api.I.get('auth/me');
      user = r['data']?['user'] as Map<String, dynamic>?;
    } catch (_) {
      user = null;
    }
    ready = true;
    notifyListeners();
    unawaited(refreshHome());
    unawaited(refreshNotifications());
  }

  Future<void> refreshHome() async {
    try {
      final r = await Api.I.get('home');
      home = r['data'] as Map<String, dynamic>;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshNotifications() async {
    try {
      final r = await Api.I.get('notifications');
      final data = r['data'];
      final list = data is Map ? (data['items'] ?? []) : (data ?? []);
      notifications =
          (list as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      notifyListeners();
    } catch (_) {}
  }

  int get unreadNotif =>
      notifications.where((n) => n['read'] == 0 || n['read'] == false).length;

  Future<void> login(String username, String password) async {
    final r = await Api.I.post('auth/login', {'username': username, 'password': password});
    final data = r['data'] as Map<String, dynamic>;
    await Api.I.setToken(data['token'] as String);
    user = data['user'] as Map<String, dynamic>;
    notifyListeners();
    unawaited(refreshHome());
    unawaited(refreshNotifications());
  }

  Future<void> register(String username, String password, String fullName) async {
    final r = await Api.I.post('auth/register', {
      'username': username,
      'password': password,
      'full_name': fullName,
    });
    final data = r['data'] as Map<String, dynamic>;
    await Api.I.setToken(data['token'] as String);
    user = data['user'] as Map<String, dynamic>;
    notifyListeners();
    unawaited(refreshHome());
  }

  Future<void> logout() async {
    try {
      await Api.I.post('auth/logout', {});
    } catch (_) {}
    await Api.I.setToken(null);
    user = null;
    home = null;
    notifications = [];
    notifyListeners();
  }

  String subjectName(String slug) {
    final list = (home?['subjects'] as List?) ?? [];
    for (final s in list) {
      if (s['slug'] == slug) return s['name'] as String;
    }
    return slug;
  }
}

void unawaited(Future<void> f) {}
