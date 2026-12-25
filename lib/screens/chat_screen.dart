import 'dart:async';
import 'package:flutter/material.dart';
import '../api.dart';
import '../state.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<Map<String, dynamic>> _msgs = [];
  Map<String, dynamic>? _pinned;
  Map<String, dynamic>? _banned;
  int _since = 0;
  Timer? _poll;
  bool _sending = false;
  String? _replyTo; // اسم المستخدم المُردَّ عليه

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _fetch(silent: true));
    _fetch();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _fetch({bool silent = false}) async {
    try {
      final r = await Api.I.get('chat/poll', {'since': '$_since'});
      final data = r['data'] as Map<String, dynamic>;
      final list = ((data['messages'] as List?) ?? []).cast<Map<String, dynamic>>();
      if (list.isNotEmpty) {
        _since = (data['server_time'] as num?)?.toInt() ?? _since;
        if (list.isNotEmpty) {
          final lastTs = (list.last['ts'] as num?)?.toInt() ?? 0;
          if (lastTs > _since) _since = lastTs;
        }
      }
      final banned = data['banned'];
      final pinned = data['pinned'];
      if (mounted) {
        setState(() {
          if (!silent || list.isNotEmpty) _msgs = list;
          _banned = banned is Map ? Map<String, dynamic>.from(banned) : null;
          _pinned = pinned is Map ? Map<String, dynamic>.from(pinned) : null;
        });
        if (!silent && list.isNotEmpty) _scrollDown();
      }
    } catch (_) {}
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final body = _input.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await Api.I.post('chat/send', {'body': body});
      _input.clear();
      setState(() => _replyTo = null);
      await _fetch();
      _scrollDown();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(Map<String, dynamic> m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الرسالة'),
        content: const Text('هل تريد حذف هذه الرسالة للجميع؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف', style: TextStyle(color: Colors.white))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.I.post('chat/delete', {'id': m['id']});
      await _fetch();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = AppState.I.user?['id'];
    final myRole = AppState.I.user?['role'];
    final canMod = myRole == 'owner' || myRole == 'mod';
    final banned = _banned != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('دردشة الطلاب'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _fetch(),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_pinned != null)
            Container(
              width: double.infinity,
              color: const Color(0xFFFFF7E6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.push_pin, size: 16, color: Color(0xFFD97706)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_pinned!['full_name'] ?? ''}: ${_pinned!['body'] ?? ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
          if (banned)
            Container(
              width: double.infinity,
              color: const Color(0xFFFEE2E2),
              padding: const EdgeInsets.all(12),
              child: Text(
                '🚫 أنت محظور من الدردشة${_banned!['reason'] != null && (_banned!['reason'] as String).isNotEmpty ? ' — ${_banned!['reason']}' : ''}',
                style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 13),
              ),
            ),
          Expanded(
            child: _msgs.isEmpty
                ? const Center(child: Text('ابدأ المحادثة — كل الطلاب يرون رسائلك'))
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: _msgs.length,
                    itemBuilder: (_, i) => _bubble(_msgs[i], myId, canMod),
                  ),
          ),
          if (_replyTo != null)
            Container(
              color: const Color(0xFFEEF0FF),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  Text('الرد على $_replyTo',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF4F46E5))),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() => _replyTo = null),
                    child: const Icon(Icons.close, size: 16),
                  ),
                ],
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      enabled: !banned,
                      maxLength: 1000,
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: banned ? 'المحظور من الدردشة' : 'اكتب رسالة… (/مساعدة للأوامر)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        isDense: true,
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF6366F1),
                    child: IconButton(
                      icon: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.send, color: Colors.white, size: 20),
                      onPressed: banned || _sending ? null : _send,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(Map<String, dynamic> m, dynamic myId, bool canMod) {
    final mine = m['user_id'] == myId;
    final deleted = m['deleted'] == true;
    final role = m['role'];
    return Align(
      alignment: mine ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: const BoxConstraints(maxWidth: 320),
        child: Card(
          color: mine ? const Color(0xFFEEF0FF) : Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
                color: role == 'owner'
                    ? const Color(0xFF6366F1)
                    : role == 'mod'
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFFE5E7EB)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(m['full_name'] ?? m['username'] ?? '',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                    if (role == 'owner' || role == 'mod') ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: role == 'owner'
                              ? const Color(0xFF6366F1)
                              : const Color(0xFFF59E0B),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(role == 'owner' ? 'مالك' : 'مشرف',
                            style: const TextStyle(fontSize: 9, color: Colors.white)),
                      ),
                    ],
                    const SizedBox(width: 8),
                    Text(m['time'] ?? '',
                        style: const TextStyle(fontSize: 10, color: Colors.black45)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  deleted ? '🗑️ تم حذف هذه الرسالة' : (m['body'] ?? ''),
                  style: TextStyle(
                    fontSize: 14,
                    color: deleted ? Colors.black45 : Colors.black87,
                    fontStyle: deleted ? FontStyle.italic : null,
                  ),
                ),
                if (!deleted && (mine || canMod))
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _act(Icons.reply, 'رد', () {
                          setState(() =>
                              _replyTo = (m['full_name'] ?? m['username']) as String);
                          _input.text = '@${m['username']} ';
                          _input.selection = TextSelection.fromPosition(
                              TextPosition(offset: _input.text.length));
                        }),
                        if (canMod && !mine)
                          _act(Icons.push_pin, 'تثبيت', () async {
                            try {
                              await Api.I.post('chat/pin', {'id': m['id']});
                              await _fetch();
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(content: Text(e.toString())));
                              }
                            }
                          }),
                        if (mine || canMod)
                          _act(Icons.delete_outline, 'حذف', () => _delete(m)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _act(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: const Color(0xFF6366F1)),
            const SizedBox(width: 3),
            Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF6366F1))),
          ],
        ),
      ),
    );
  }
}
