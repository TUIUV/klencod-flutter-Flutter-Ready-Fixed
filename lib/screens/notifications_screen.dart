import 'package:flutter/material.dart';
import '../api.dart';
import '../state.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      await Api.I.post('notifications/read', {});
      await AppState.I.refreshNotifications();
      _items = AppState.I.notifications;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_items.isEmpty) {
      return const Center(child: Text('لا إشعارات حالياً'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final n = _items[i];
          final type = (n['type'] ?? 'info') as String;
          final icon = type == 'exam'
              ? Icons.quiz
              : type == 'system'
                  ? Icons.info_outline
                  : Icons.campaign_outlined;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFEEF0FF),
                child: Icon(icon, color: const Color(0xFF6366F1), size: 20),
              ),
              title: Text(n['title'] ?? '',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              subtitle: Text(n['body'] ?? '',
                  style: const TextStyle(fontSize: 12.5, color: Colors.black54)),
              trailing: Text(n['created_at'] ?? '',
                  style: const TextStyle(fontSize: 10, color: Colors.black45)),
            ),
          );
        },
      ),
    );
  }
}
