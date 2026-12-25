import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../state.dart';

/// الملازم والملخصات — قسمان في شاشة واحدة.
class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({super.key});
  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> {
  int _tab = 0;
  List<Map<String, dynamic>> _handouts = [];
  List<Map<String, dynamic>> _summaries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final h = await Api.I.get('handouts');
      final s = await Api.I.get('summaries');
      _handouts = ((h['data'] as List?) ?? []).cast<Map<String, dynamic>>();
      _summaries = ((s['data'] as List?) ?? []).cast<Map<String, dynamic>>();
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
    final list = _tab == 0 ? _handouts : _summaries;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('ملازم'), icon: Icon(Icons.description_outlined)),
              ButtonSegment(value: 1, label: Text('ملخصات'), icon: Icon(Icons.summarize_outlined)),
            ],
            selected: {_tab},
            onSelectionChanged: (v) => setState(() => _tab = v.first),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : list.isEmpty
                  ? const Center(child: Text('لا محتوى بعد — يُضاف من لوحة الإدارة'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: list.length,
                        itemBuilder: (_, i) {
                          final m = list[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFFEEF0FF),
                                child: Icon(
                                  _tab == 0 ? Icons.description : Icons.summarize,
                                  color: const Color(0xFF6366F1),
                                ),
                              ),
                              title: Text(m['title'] ?? '',
                                  style: const TextStyle(
                                      fontSize: 14, fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                AppState.I.subjectName(m['subject'] ?? '') +
                                    (m['teacher'] != null && (m['teacher'] as String).isNotEmpty
                                        ? ' · ${m['teacher']}'
                                        : ''),
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: const Icon(Icons.picture_as_pdf_outlined,
                                  color: Color(0xFFEF4444)),
                              onTap: () {
                                final url = m['file'] ?? '';
                                if (url.isNotEmpty) {
                                  launchUrl(Uri.parse(Api.I.fileUrl(url)),
                                      mode: LaunchMode.externalApplication);
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}
