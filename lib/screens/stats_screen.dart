import 'package:flutter/material.dart';
import '../api.dart';
import '../state.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  Map<String, dynamic>? _stats;
  List<Map<String, dynamic>> _attempts = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final s = await Api.I.get('stats');
      final a = await Api.I.get('exam/attempts');
      if (mounted) {
        setState(() {
          _stats = s['data'] as Map<String, dynamic>;
          _attempts = ((a['data'] as List?) ?? []).cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return Center(child: Text(_error!));
    final st = _stats;
    if (st == null) return const Center(child: CircularProgressIndicator());

    final subjects = ((st['by_subject'] as List?) ?? []).cast<Map<String, dynamic>>();
    final trained = ((st['subjects_trained'] as List?) ?? []).length;
    final avgPct = st['avg_pct'] ?? 0;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              _kpi('المحاولات', '${st['total_exams'] ?? _attempts.length}'),
              const SizedBox(width: 10),
              _kpi('المتوسط', '$avgPct%'),
              const SizedBox(width: 10),
              _kpi('مواد تدربت', '$trained'),
            ],
          ),
          const SizedBox(height: 16),
          const Text('الأداء حسب المادة',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 8),
          ...subjects.map((s) {
            final pct = ((s['avg'] as num?) ?? 0).toDouble();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: Text(s['name'] ?? '',
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600))),
                      Text('${pct.toStringAsFixed(0)}% · ${s['n'] ?? 0} محاولة · الأفضل ${s['best'] ?? 0}%',
                          style: const TextStyle(fontSize: 12, color: Colors.black54)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: pct / 100,
                      minHeight: 9,
                      backgroundColor: const Color(0xFFE5E7EB),
                      valueColor: AlwaysStoppedAnimation(
                        pct >= 75
                            ? const Color(0xFF10B981)
                            : pct >= 50
                                ? const Color(0xFF6366F1)
                                : const Color(0xFFF59E0B),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 14),
          const Text('آخر المحاولات',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 8),
          if (_attempts.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: Text('لا محاولات بعد — ابدأ أول امتحان 💪')),
              ),
            ),
          ..._attempts.take(15).map((a) {
            final pct = ((a['pct'] as num?) ?? 0).toDouble();
            final passed = pct >= 50;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  radius: 20,
                  backgroundColor:
                      passed ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
                  child: Text('${pct.toStringAsFixed(0)}%',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: passed ? const Color(0xFF059669) : const Color(0xFFDC2626))),
                ),
                title: Text(
                  AppState.I.subjectName(a['subject'] ?? '') +
                      (a['merged'] == true ? ' (مدمج)' : ''),
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${a['exam_type'] == 'wzr' ? 'وزاري' : a['exam_type'] == 'merged' ? 'مدمج' : 'تمهيدي'} · ${a['at'] ?? ''}',
                  style: const TextStyle(fontSize: 11.5),
                ),
                trailing: Text('${a['score'] ?? 0}/${a['max'] ?? 0}',
                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ),
            );
          }),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _kpi(String label, String value) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(
            children: [
              Text(value,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(label,
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
