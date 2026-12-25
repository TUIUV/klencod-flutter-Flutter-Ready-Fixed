import 'dart:async';
import 'package:flutter/material.dart';
import '../api.dart';
import '../main.dart';
import '../state.dart';

class ExamsScreen extends StatefulWidget {
  const ExamsScreen({super.key});
  @override
  State<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends State<ExamsScreen> {
  String _type = 'tmh';
  String? _subject;
  Map<String, dynamic>? _pattern;
  bool _busy = false;
  String? _error;
  int _itemsPer = 0; // 0 = حسب النمط
  bool _review = false;

  static const _types = [
    ('tmh', '📗', 'تمهيدي', 'امتحان تمهيدي وفق نمط الوزارة'),
    ('wzr', '🏛️', 'وزاري تدريبي', 'تدريب على نمط الامتحان الوزاري'),
    ('merged', '📖', 'مدمج: الإسلامية + العربية', 'ورقة أساسية مشتركة بدرجات كل مادة'),
  ];

  @override
  void initState() {
    super.initState();
    _subject ??= 'islamic';
    _loadPattern();
  }

  Future<void> _loadPattern() async {
    setState(() { _error = null; _pattern = null; });
    try {
      final qs = _type == 'merged'
          ? {'type': 'merged'}
          : {'subject': _subject!, 'type': _type};
      final r = await Api.I.get('exam/pattern', qs);
      if (mounted) setState(() => _pattern = r['data'] as Map<String, dynamic>);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _generate() async {
    setState(() => _busy = true);
    try {
      final body = <String, dynamic>{
        'subject': _type == 'merged' ? 'merged' : _subject,
        'exam_type': _type,
        'review_mode': _review,
        'items_per_section': _itemsPer,
      };
      final r = await Api.I.post('exam/generate', body);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ExamTakeScreen(paper: r['data'] as Map<String, dynamic>),
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ((AppState.I.home?['subjects'] as List?) ?? []).cast<Map<String, dynamic>>();
    final pat = _pattern;
    return Scaffold(
      appBar: AppBar(title: const Text('امتحني')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('اختر نوع الامتحان والمادة — الأسئلة من نمط الامتحانات الرسمية مع منع التكرار',
              style: TextStyle(color: Colors.black54, fontSize: 13)),
          const SizedBox(height: 12),
          Row(
            children: _types.map((t) {
              final on = _type == t.$1;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      setState(() {
                        _type = t.$1;
                        if (_type == 'merged') _subject = null;
                        _subject ??= 'islamic';
                      });
                      _loadPattern();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: on ? const Color(0xFFEEF0FF) : Colors.white,
                        border: Border.all(
                          color: on ? const Color(0xFF6366F1) : const Color(0xFFE5E7EB),
                          width: on ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(t.$2, style: const TextStyle(fontSize: 20)),
                          const SizedBox(height: 4),
                          Text(t.$3,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: on ? const Color(0xFF6366F1) : Colors.black87)),
                          const SizedBox(height: 2),
                          Text(t.$4,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10, color: Colors.black45)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (_type != 'merged') ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: subjects.map((s) {
                final on = s['slug'] == _subject;
                return ChoiceChip(
                  label: Text(s['name'] as String),
                  selected: on,
                  onSelected: (_) {
                    setState(() => _subject = s['slug'] as String);
                    _loadPattern();
                  },
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
          if (pat == null && _error == null)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (pat != null) _patternCard(pat),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text('عدد الفروع لكل سؤال: ',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(width: 8),
                      DropdownButton<int>(
                        value: _itemsPer,
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('حسب النمط')),
                          DropdownMenuItem(value: 2, child: Text('2')),
                          DropdownMenuItem(value: 3, child: Text('3')),
                          DropdownMenuItem(value: 4, child: Text('4')),
                        ],
                        onChanged: (v) => setState(() => _itemsPer = v ?? 0),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('وضع المراجعة (إظهار الإجابة مع السؤال)',
                        style: TextStyle(fontSize: 13)),
                    value: _review,
                    onChanged: (v) => setState(() => _review = v),
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _generate,
                      icon: _busy
                          ? const SizedBox(
                              width: 18, height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.play_arrow),
                      label: Text(_busy ? 'جاري بناء الورقة…' : 'ابدأ الامتحان'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _patternCard(Map<String, dynamic> pat) {
    final sections = (pat['sections'] as List).cast<Map<String, dynamic>>();
    final total = pat['total'] ?? 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('نمط الورقة — $total درجة · ${sections.length} أسئلة',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            ...sections.map((s) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(
                          child: Text(s['name'] ?? '',
                              style: const TextStyle(fontSize: 13))),
                      Text('${s['marks']} درجة',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF6366F1))),
                    ],
                  ),
                )),
            if (pat['duration'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('المدة: ${pat['duration']}',
                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ),
          ],
        ),
      ),
    );
  }
}

/* ===================== أثناء الامتحان ===================== */

class ExamTakeScreen extends StatefulWidget {
  final Map<String, dynamic> paper;
  const ExamTakeScreen({super.key, required this.paper});
  @override
  State<ExamTakeScreen> createState() => _ExamTakeScreenState();
}

class _ExamTakeScreenState extends State<ExamTakeScreen> {
  late final Map<String, dynamic> _paper;
  final Map<int, Map<int, String>> _answers = {};
  final Map<int, List<int>> _skippedBranches = {};
  int? _skippedQ;
  late int _secondsLeft;
  Timer? _timer;
  final DateTime _startedAt = DateTime.now();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _paper = widget.paper;
    final meta = _paper['meta'] as Map<String, dynamic>;
    _secondsLeft = ((meta['duration_min'] ?? 180) as num).toInt() * 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 0) {
        t.cancel();
        _submit(auto: true);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _clock {
    final m = _secondsLeft ~/ 60, s = _secondsLeft % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _submit({bool auto = false}) async {
    if (_submitting) return;
    if (!auto) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('تسليم الامتحان'),
          content: const Text('هل أنت متأكد من تسليم الورقة والحصول على النتيجة؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('تسليم وتصحيح')),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _submitting = true);
    _timer?.cancel();
    try {
      final meta = Map<String, dynamic>.from(_paper['meta'] as Map);
      meta['subject'] = _paper['subject'] ?? 'merged';
      final r = await Api.I.post('exam/submit', {
        'paper': _paper,
        'answers': _answers.map((k, v) => MapEntry('$k', v.map((a, b) => MapEntry('$a', b)))),
        'meta': meta,
        'skipped_question_idx': _skippedQ,
        'skipped_branches':
            _skippedBranches.map((k, v) => MapEntry('$k', v)),
        'duration_sec': DateTime.now().difference(_startedAt).inSeconds,
      });
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => ExamResultScreen(
          result: r['data'] as Map<String, dynamic>,
          paper: _paper,
          answers: _answers,
        ),
      ));
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
        _timer = Timer.periodic(const Duration(seconds: 1), (t) {
          if (_secondsLeft <= 0) {
            t.cancel();
            _submit(auto: true);
          } else {
            setState(() => _secondsLeft--);
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = (_paper['sections'] as List).cast<Map<String, dynamic>>();
    final meta = _paper['meta'] as Map<String, dynamic>;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${meta['label'] ?? 'الامتحان'}'),
          actions: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(left: 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _secondsLeft < 300 ? Colors.red : const Color(0xFF6366F1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(_clock,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            for (var si = 0; si < sections.length; si++) _section(sections[si], si),
            const SizedBox(height: 90),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _submitting ? null : () => _submit(),
          icon: const Icon(Icons.send),
          label: Text(_submitting ? 'جاري التصحيح…' : 'تسليم وتصحيح'),
        ),
      ),
    );
  }

  Widget _section(Map<String, dynamic> sec, int si) {
    final items = (sec['items'] as List).cast<Map<String, dynamic>>();
    final required = (sec['requiredCount'] ?? items.length) as int;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child: Text(sec['title'] ?? sec['name'] ?? '',
                        style: const TextStyle(fontWeight: FontWeight.w800))),
                Chip(
                  label: Text('${sec['totalMarks']} درجة',
                      style: const TextStyle(fontSize: 11, color: Colors.white)),
                  backgroundColor: const Color(0xFF6366F1),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (var bi = 0; bi < items.length; bi++) _branch(sec, si, items[bi], bi, required),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('أترك هذا السؤال كاملاً (يُخصم من الدرجة القصوى)',
                  style: TextStyle(fontSize: 12)),
              value: _skippedQ == si,
              onChanged: (v) => setState(() => _skippedQ = v == true ? si : null),
            ),
          ],
        ),
      ),
    );
  }

  Widget _branch(Map<String, dynamic> sec, int si, Map<String, dynamic> it, int bi, int required) {
    final skipped = (_skippedBranches[si] ?? []).contains(bi) || _skippedQ == si;
    final qType = (it['type'] ?? 'text') as String;
    final prompt = '${it['text'] ?? it['prompt'] ?? ''}';
    final options = (it['options'] as List?)?.cast<String>();
    final current = _answers[si]?[bi] ?? '';

    Widget input;
    if (qType == 'tf') {
      input = Row(
        children: [
          ChoiceChip(
            label: const Text('صحيح'),
            selected: current == 'صحيح',
            onSelected: skipped
                ? null
                : (_) => setState(() {
                      (_answers[si] ??= {})[bi] = 'صحيح';
                    }),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('خطأ'),
            selected: current == 'خطأ',
            onSelected: skipped
                ? null
                : (_) => setState(() {
                      (_answers[si] ??= {})[bi] = 'خطأ';
                    }),
          ),
        ],
      );
    } else if (options != null && options.isNotEmpty) {
      input = Column(
        children: [
          for (var oi = 0; oi < options.length; oi++)
            RadioListTile<String>(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(options[oi], style: const TextStyle(fontSize: 13)),
              value: String.fromCharCode(65 + oi),
              groupValue: current.isEmpty ? null : current,
              onChanged: skipped
                  ? null
                  : (v) => setState(() {
                        (_answers[si] ??= {})[bi] = v!;
                      }),
            ),
        ],
      );
    } else {
      input = TextFormField(
        enabled: !skipped,
        initialValue: current,
        decoration: const InputDecoration(
          isDense: true,
          border: OutlineInputBorder(),
          hintText: 'اكتب إجابتك…',
        ),
        onChanged: (v) => setState(() {
          (_answers[si] ??= {})[bi] = v;
        }),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: skipped ? const Color(0xFFF3F4F6) : const Color(0xFFF9FAFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: const Color(0xFF6366F1),
                child: Text('${bi + 1}',
                    style: const TextStyle(fontSize: 11, color: Colors.white)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(prompt,
                    style: TextStyle(
                        fontSize: 14,
                        decoration: skipped ? TextDecoration.lineThrough : null)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          input,
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() {
                final arr = _skippedBranches[si] = _skippedBranches[si] ?? [];
                if (arr.contains(bi)) {
                  arr.remove(bi);
                } else {
                  arr.add(bi);
                }
              }),
              icon: Icon(
                skipped ? Icons.undo : Icons.skip_next,
                size: 16,
                color: const Color(0xFF6366F1),
              ),
              label: Text(skipped ? 'إلغاء التخطي' : 'تخطي هذا الفرع',
                  style: const TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }
}

/* ===================== النتيجة ===================== */

class ExamResultScreen extends StatelessWidget {
  final Map<String, dynamic> result;
  final Map<String, dynamic> paper;
  final Map<int, Map<int, String>> answers;
  const ExamResultScreen(
      {super.key, required this.result, required this.paper, required this.answers});

  @override
  Widget build(BuildContext context) {
    final pct = (result['pct'] as num?)?.toInt() ?? 0;
    final score = result['score'] ?? 0;
    final max = result['max'] ?? 0;
    final passed = result['passed'] == true;
    final details = ((result['details'] as List?) ?? []).cast<Map<String, dynamic>>();
    final sections = ((paper['sections'] as List?) ?? []).cast<Map<String, dynamic>>();
    final meta = (paper['meta'] as Map<String, dynamic>?) ?? {};

    // درجات المواد (للمدمج) — تُحسب من التفاصيل مثل الموقع
    final perSubj = <String, List<double>>{};
    for (final d in details) {
      final qi = (d['qIndex'] as num?)?.toInt() ?? -1;
      if (qi < 0 || qi >= sections.length) continue;
      final k = (sections[qi]['subject'] as String?) ?? '?';
      final arr = perSubj[k] = perSubj[k] ?? [0, 0];
      arr[0] += ((d['score'] as num?) ?? 0).toDouble();
      arr[1] += ((d['max'] as num?) ?? 0).toDouble();
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('النتيجة')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: passed
                      ? const [Color(0xFF10B981), Color(0xFF059669)]
                      : const [Color(0xFFEF4444), Color(0xFFF97316)],
                ),
              ),
              child: Column(
                children: [
                  Text(meta['label'] ?? '',
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 6),
                  Text(passed ? '✅ نجاح — أحسنت!' : '📘 يحتاج مراجعة أكثر',
                      style: const TextStyle(color: Colors.white, fontSize: 15)),
                  const SizedBox(height: 6),
                  Text('$pct%',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 52, fontWeight: FontWeight.w900)),
                  Text('الدرجة: $score من $max',
                      style: const TextStyle(color: Colors.white70, fontSize: 15)),
                  if (meta['merged'] == true && perSubj.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: perSubj.entries
                          .map((e) => Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                    '${AppState.I.subjectName(e.key)}: ${e.value[0].round()} / ${e.value[1].round()}',
                                    style: const TextStyle(color: Colors.white, fontSize: 12)),
                              ))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text('📋 التصحيح التفصيلي',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            ...details.map((d) {
              final qi = (d['qIndex'] as num?)?.toInt() ?? -1;
              final sec = (qi >= 0 && qi < sections.length) ? sections[qi] : null;
              final items = ((d['items'] as List?) ?? []).cast<Map<String, dynamic>>();
              final secOk = ((d['score'] as num?) ?? 0) >= ((d['max'] as num?) ?? 1) * 0.6;
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(sec?['title'] ?? '',
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                          Container(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: secOk ? const Color(0xFFD1FAE5) : const Color(0xFFFFF3E0),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                                '${d['score'] ?? 0} / ${d['max'] ?? 0}',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: secOk
                                        ? const Color(0xFF059669)
                                        : const Color(0xFFD97706))),
                          ),
                        ],
                      ),
                      const Divider(),
                      ...items.asMap().entries.map((e) {
                        final it = e.value;
                        final bi = e.key;
                        if (it['got'] == null) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 4),
                            child: Text('فروع متروكة — لم تُحتسب',
                                style: TextStyle(fontSize: 12, color: Colors.black45)),
                          );
                        }
                        final ok = it['ok'] == true;
                        final qText = (sec != null &&
                                bi < ((sec['items'] as List?) ?? []).length)
                            ? ((sec['items'] as List)[bi]['text'] ??
                                (sec['items'] as List)[bi]['prompt'] ??
                                '')
                            : '';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(ok ? '✔' : '✘',
                                      style: TextStyle(
                                          color: ok ? Colors.green : Colors.red,
                                          fontWeight: FontWeight.w800)),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text('$qText',
                                        style: const TextStyle(
                                            fontSize: 13, fontWeight: FontWeight.w600)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text('الصواب: ${it['correct'] ?? '—'}',
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF059669),
                                      fontWeight: FontWeight.w700)),
                              if (!ok)
                                Text('إجابتك: ${it['your'] ?? '(فارغة)'}',
                                    style: const TextStyle(
                                        fontSize: 12.5, color: Colors.black54)),
                              Text('+${it['got']} درجة',
                                  style: const TextStyle(
                                      fontSize: 11, color: Colors.black45)),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('العودة'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      tabIndex.value = 1;
                      Navigator.pop(context);
                    },
                    child: const Text('امتحان آخر'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
