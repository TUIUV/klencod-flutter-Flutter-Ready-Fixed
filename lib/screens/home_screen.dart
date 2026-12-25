import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../state.dart';
import '../main.dart';
import 'materials_screen.dart';
import 'stats_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _timer;
  Duration _left = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final dateStr =
        (AppState.I.home?['exam_date'] as String?) ?? '2027-02-10';
    final target = DateTime.parse('$dateStr 08:00:00').toLocal();
    setState(() {
      _left = target.difference(DateTime.now());
      if (_left.isNegative) _left = Duration.zero;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = AppState.I;
    final home = st.home;
    if (home == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final tips = ((home['tips'] as List?) ?? []).cast<Map<String, dynamic>>();
    final announcements = ((home['announcements'] as List?) ?? []).cast<Map<String, dynamic>>();
    final books = ((home['books'] as List?) ?? []).cast<Map<String, dynamic>>();
    final notice = (home['exam_notice'] as String?) ?? '';
    final welcome = (home['welcome_message'] as String?) ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('الرئيسية'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => openSub(context, 'الإشعارات', const NotificationsScreen()),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => AppState.I.refreshHome(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _countdownCard(),
            const SizedBox(height: 14),
            if (notice.isNotEmpty) _noticeCard(notice),
            if (welcome.isNotEmpty) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(welcome, style: const TextStyle(fontSize: 15)),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                _quickAction(context, Icons.quiz_outlined, 'امتحني', 1),
                const SizedBox(width: 10),
                _quickAction(context, Icons.menu_book_outlined, 'الكتب', 2),
                const SizedBox(width: 10),
                _quickActionSub(context, Icons.notes_outlined, 'الملازم', () =>
                    openSub(context, 'الملازم والملخصات', const MaterialsScreen())),
                const SizedBox(width: 10),
                _quickActionSub(context, Icons.bar_chart_outlined, 'إحصائياتي', () =>
                    openSub(context, 'الإحصائيات', const StatsScreen())),
              ],
            ),
            if (announcements.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text('📢 إعلانات الإدارة',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 8),
              ...announcements.map((a) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.campaign_outlined, color: Color(0xFF6366F1)),
                      title: Text(a['title'] ?? ''),
                      subtitle: Text(a['body'] ?? ''),
                    ),
                  )),
            ],
            const SizedBox(height: 20),
            const Text('💡 نصائح اليوم',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            ...tips.take(6).map((t) => Card(
                  child: ListTile(
                    leading: const Text('💡', style: TextStyle(fontSize: 20)),
                    title: Text(t['body'] ?? '', style: const TextStyle(fontSize: 14)),
                  ),
                )),
            const SizedBox(height: 20),
            const Text('📚 أحدث الكتب',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            ...books.take(4).map((b) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.book_outlined, color: Color(0xFF6366F1)),
                    title: Text(b['title'] ?? ''),
                    subtitle: Text(st.subjectName(b['subject'] ?? '')),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: () => launchUrl(Uri.parse('https://drive.google.com/file/d/${b['drive_id']}/view'), mode: LaunchMode.externalApplication),
                  ),
                )),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _countdownCard() {
    final d = _left.inDays;
    final h = _left.inHours % 24;
    final m = _left.inMinutes % 60;
    final s = _left.inSeconds % 60;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Column(
        children: [
          const Text('العدّاد التنازلي لامتحان الثالث المتوسط الخارجي',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _cdBox(d.toString().padLeft(2, '0'), 'يوم'),
              _cdBox(h.toString().padLeft(2, '0'), 'ساعة'),
              _cdBox(m.toString().padLeft(2, '0'), 'دقيقة'),
              _cdBox(s.toString().padLeft(2, '0'), 'ثانية'),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'الموعد: ${DateFormat('yyyy/MM/dd').format(DateTime.parse('${(AppState.I.home?['exam_date'] ?? '2027-02-10')} 00:00:00'))}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _cdBox(String v, String l) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 5),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(v,
              style: const TextStyle(
                  color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
          Text(l, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _noticeCard(String text) {
    return Card(
      color: const Color(0xFFFFF7E6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.info_outline, color: Color(0xFFD97706)),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
          ],
        ),
      ),
    );
  }

  Widget _quickAction(BuildContext ctx, IconData icon, String label, int tab) {
    return Expanded(
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () { tabIndex.value = tab; },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                Icon(icon, color: const Color(0xFF6366F1)),
                const SizedBox(height: 6),
                Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickActionSub(BuildContext ctx, IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                Icon(icon, color: const Color(0xFF6366F1)),
                const SizedBox(height: 6),
                Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
