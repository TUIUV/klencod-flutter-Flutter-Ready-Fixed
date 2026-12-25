import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../state.dart';

class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});
  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  List<Map<String, dynamic>> _books = [];
  String _q = '';
  String _subject = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final qs = <String, String>{};
      if (_q.isNotEmpty) qs['q'] = _q;
      if (_subject.isNotEmpty) qs['subject'] = _subject;
      final r = await Api.I.get('books', qs.isEmpty ? null : qs);
      _books = ((r['data'] as List?) ?? []).cast<Map<String, dynamic>>();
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
    final subjects = ((AppState.I.home?['subjects'] as List?) ?? []).cast<Map<String, dynamic>>();
    return Scaffold(
      appBar: AppBar(title: const Text('الكتب الدراسية')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'ابحث عن كتاب…',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onSubmitted: (v) { _q = v; _load(); },
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                ChoiceChip(
                  label: const Text('الكل'),
                  selected: _subject.isEmpty,
                  onSelected: (_) { _subject = ''; _load(); },
                ),
                const SizedBox(width: 6),
                ...subjects.map((s) => Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ChoiceChip(
                        label: Text(s['name'] as String),
                        selected: _subject == s['slug'],
                        onSelected: (_) { _subject = s['slug'] as String; _load(); },
                      ),
                    )),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _books.isEmpty
                    ? const Center(child: Text('لا كتب مطابقة'))
                    : GridView.builder(
                        padding: const EdgeInsets.all(14),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 200,
                          childAspectRatio: 0.78,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: _books.length,
                        itemBuilder: (_, i) {
                          final b = _books[i];
                          final color = _colorFor(b['subject'] ?? '');
                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => launchUrl(
                                  Uri.parse('https://drive.google.com/file/d/${b['drive_id']}/view'),
                                  mode: LaunchMode.externalApplication),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: Container(
                                      color: color.withOpacity(0.15),
                                      child: Icon(Icons.menu_book, size: 56, color: color),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          b['title'] ?? '',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 13, fontWeight: FontWeight.w700),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                AppState.I.subjectName(b['subject'] ?? ''),
                                                style: const TextStyle(
                                                    fontSize: 11, color: Colors.black54),
                                              ),
                                            ),
                                            const Icon(Icons.download_for_offline_outlined,
                                                size: 16, color: Color(0xFF6366F1)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Color _colorFor(String slug) {
    switch (slug) {
      case 'math':
        return const Color(0xFF3B82F6);
      case 'bio':
        return const Color(0xFF10B981);
      case 'chem':
        return const Color(0xFFF59E0B);
      case 'phys':
        return const Color(0xFF8B5CF6);
      case 'arabic':
        return const Color(0xFFEF4444);
      case 'islamic':
        return const Color(0xFF14B8A6);
      case 'eng_sb':
        return const Color(0xFFEC4899);
      default:
        return const Color(0xFF6366F1);
    }
  }
}
