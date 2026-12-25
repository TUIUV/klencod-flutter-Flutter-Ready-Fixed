import 'package:flutter/material.dart';
import '../api.dart';
import '../state.dart';
import '../main.dart';
import 'stats_screen.dart';
import 'materials_screen.dart';
import 'notifications_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _name = TextEditingController(text: AppState.I.user?['full_name'] ?? '');
  late final _email = TextEditingController(text: (AppState.I.user?['email'] ?? '') as String);
  bool _notif = (AppState.I.user?['notifications_enabled'] ?? 1) == 1;
  bool _busy = false;
  final _server = TextEditingController(text: Api.I.base);

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final r = await Api.I.post('auth/update', {
        'full_name': _name.text.trim(),
        'email': _email.text.trim(),
        'notifications_enabled': _notif ? 1 : 0,
      });
      final u = r['data'];
      if (u is Map) AppState.I.user = Map<String, dynamic>.from(u);
      await Api.I.setBase(_server.text);
      await Api.I.load();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تم حفظ البيانات ✓')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changePass() async {
    final cur = TextEditingController();
    final nw = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغيير كلمة المرور'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: cur,
                obscureText: true,
                decoration:
                    const InputDecoration(labelText: 'الحالية', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(
                controller: nw,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'الجديدة (6 أحرف+)', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تغيير')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.I.post('auth/update', {
        'current_password': cur.text,
        'new_password': nw.text,
      });
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تم تغيير كلمة المرور ✓')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = AppState.I.user ?? {};
    final isStaff = AppState.I.isStaff;
    return Scaffold(
      appBar: AppBar(title: const Text('حسابي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: const Color(0xFF6366F1),
                    child: Text(
                      ((u['full_name'] ?? u['username'] ?? '?').toString()).characters.first.toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u['full_name'] ?? '',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        Text('@${u['username'] ?? ''}',
                            style: const TextStyle(fontSize: 13, color: Colors.black54)),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isStaff ? const Color(0xFFEEF0FF) : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            u['role'] == 'owner'
                                ? 'مالك المنصة'
                                : u['role'] == 'mod'
                                    ? 'مشرف'
                                    : 'طالب',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isStaff ? const Color(0xFF6366F1) : Colors.black54),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.bar_chart, color: Color(0xFF6366F1)),
                  title: const Text('الإحصائيات والمحاولات'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () =>
                      openSub(context, 'الإحصائيات', const StatsScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined, color: Color(0xFF6366F1)),
                  title: const Text('الملازم والملخصات'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => openSub(context, 'الملازم والملخصات', const MaterialsScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined, color: Color(0xFF6366F1)),
                  title: const Text('الإشعارات'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () =>
                      openSub(context, 'الإشعارات', const NotificationsScreen()),
                ),
                if (isStaff)
                  ListTile(
                    leading: const Icon(Icons.admin_panel_settings, color: Color(0xFFD97706)),
                    title: const Text('لوحة التحكم (إدارة)'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () {
                      // تُفتح في المتصفح — اللوحة الكاملة متاحة على الموقع
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text(
                              'لوحة التحكم الكاملة متاحة عبر الموقع بنفس حسابك وصلاحيتك')));
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('تعديل البيانات',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(
                        labelText: 'الاسم الكامل', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _email,
                    decoration: const InputDecoration(
                        labelText: 'البريد الإلكتروني (اختياري)',
                        border: OutlineInputBorder(),
                        isDense: true),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _server,
                    decoration: const InputDecoration(
                      labelText: 'عنوان الخادم (API)',
                      hintText: 'https://site.com/api/index.php',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('استقبال الإشعارات', style: TextStyle(fontSize: 14)),
                    value: _notif,
                    onChanged: (v) => setState(() => _notif = v),
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: FilledButton(
                      onPressed: _busy ? null : _save,
                      child: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('حفظ التعديلات'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: _changePass,
                      icon: const Icon(Icons.lock_outline, size: 18),
                      label: const Text('تغيير كلمة المرور'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
              onTap: () async {
                await AppState.I.logout();
                tabIndex.value = 0;
              },
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
