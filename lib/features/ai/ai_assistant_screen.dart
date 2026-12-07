import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';

class _Msg {
  final bool fromUser;
  final String text;
  final Map<String, dynamic>? proposal;
  String state; // pending, saving, saved, dismissed

  _Msg({
    required this.fromUser,
    required this.text,
    this.proposal,
    this.state = 'pending',
  });
}

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final supabase = Supabase.instance.client;
  final inputController = TextEditingController();
  final scrollController = ScrollController();

  final List<_Msg> messages = [];
  bool sending = false;

  static const suggestions = [
    'Class 10 Maths mein kitne chapters draft hain?',
    'Kaun se chapters mein abhi koi test nahi hai?',
    'Polynomials ke 4 topics likho',
    'Polynomials ka practice test banao, 10 MCQ + 10 written',
  ];

  @override
  void dispose() {
    inputController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients) return;
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? inputController.text).trim();
    if (text.isEmpty || sending) return;

    setState(() {
      messages.add(_Msg(fromUser: true, text: text));
      sending = true;
      inputController.clear();
    });
    _scrollDown();

    try {
      final history = messages
          .where((m) => m.text.trim().isNotEmpty)
          .map((m) => {
                'role': m.fromUser ? 'user' : 'assistant',
                'text': m.text,
              })
          .toList();

      final res = await supabase.functions.invoke(
        'shikhar-ai',
        body: {'messages': history},
      );

      final data = res.data;

      if (data is! Map) {
        throw Exception('Unexpected reply from server');
      }

      if (data['error'] != null) {
        throw Exception(data['error'].toString());
      }

      final proposal = data['proposal'] is Map
          ? Map<String, dynamic>.from(data['proposal'] as Map)
          : null;

      if (!mounted) return;
      setState(() {
        messages.add(_Msg(
          fromUser: false,
          text: (data['reply'] ?? '').toString(),
          proposal: proposal,
        ));
        sending = false;
      });
    } on FunctionException catch (e) {
      final d = e.details;
      final msg = d is Map && d['error'] != null
          ? d['error'].toString()
          : 'Server error ${e.status}';
      _addError(msg);
    } catch (e) {
      _addError(e.toString());
    }

    _scrollDown();
  }

  void _addError(String msg) {
    if (!mounted) return;
    setState(() {
      messages.add(_Msg(fromUser: false, text: 'Error: $msg'));
      sending = false;
    });
  }

  // ---------------------------------------------------------
  // SAVE (only after admin confirms)
  // ---------------------------------------------------------

  Future<void> _confirmSave(_Msg msg) async {
    final p = msg.proposal;
    if (p == null || msg.state != 'pending') return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Save karun?'),
        content: Text(
          '${p['summary'] ?? ''}\n\nYeh sab DRAFT ke roop mein save hoga. '
          'Students ko tab dikhega jab tum publish karoge.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Nahi'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Haan, save karo'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    setState(() => msg.state = 'saving');

    try {
      Map<String, dynamic> details;

      if (p['type'] == 'add_topics') {
        details = await _saveTopics(p);
      } else if (p['type'] == 'add_test') {
        details = await _saveTest(p);
      } else {
        throw Exception('Unknown proposal type');
      }

      try {
        await supabase.from('ai_audit_log').insert({
          'action': p['type'],
          'summary': (p['summary'] ?? '').toString(),
          'details': details,
        });
      } catch (_) {
        _toast('Saved, but audit log write failed.');
      }

      if (!mounted) return;
      setState(() => msg.state = 'saved');
      _toast('Saved as draft');
    } catch (e) {
      if (!mounted) return;
      setState(() => msg.state = 'pending');
      _toast('Save failed: $e');
    }
  }

  Future<Map<String, dynamic>> _saveTopics(Map<String, dynamic> p) async {
    final chapterId = p['chapter_id'];

    final existing = List<Map<String, dynamic>>.from(
      await supabase
          .from('learning_topics')
          .select('topic_order')
          .eq('chapter_id', chapterId),
    );

    var next = 1;
    for (final r in existing) {
      final n = (r['topic_order'] as num?)?.toInt() ?? 0;
      if (n >= next) next = n + 1;
    }

    final topics = List<Map<String, dynamic>>.from(
      (p['topics'] as List).map((e) => Map<String, dynamic>.from(e as Map)),
    );

    final rows = <Map<String, dynamic>>[];
    for (var i = 0; i < topics.length; i++) {
      rows.add({
        'chapter_id': chapterId,
        'title': topics[i]['title'],
        'content': topics[i]['content'],
        'topic_order': next + i,
        'is_published': false,
      });
    }

    await supabase.from('learning_topics').insert(rows);

    return {
      'chapter_id': chapterId,
      'chapter_title': p['chapter_title'],
      'topic_titles': topics.map((t) => t['title']).toList(),
    };
  }

  Future<Map<String, dynamic>> _saveTest(Map<String, dynamic> p) async {
    final test = await supabase
        .from('learning_tests')
        .insert({
          'subject_id': p['subject_id'],
          'chapter_id': p['chapter_id'],
          'title': p['title'],
          'description': p['description'],
          'test_type': p['test_type'],
          'is_published': false,
        })
        .select('id')
        .single();

    final testId = test['id'];

    try {
      final qs = List<Map<String, dynamic>>.from(
        (p['questions'] as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );

      final rows = <Map<String, dynamic>>[];

      for (var i = 0; i < qs.length; i++) {
        final q = qs[i];
        final isMcq = q['type'] == 'mcq';
        final o = isMcq ? Map<String, dynamic>.from(q['options'] as Map) : null;

        rows.add({
          'test_id': testId,
          'question_type': isMcq ? 'mcq' : 'written',
          'question_text': q['text'],
          'question_order': i + 1,
          'option_a': o?['a'],
          'option_b': o?['b'],
          'option_c': o?['c'],
          'option_d': o?['d'],
          'correct_option': isMcq ? q['correct'] : null,
          'model_answer': isMcq ? null : q['model_answer'],
          'marks': q['marks'] ?? 1,
        });
      }

      await supabase.from('test_questions').insert(rows);

      return {
        'test_id': testId,
        'title': p['title'],
        'subject': p['subject_name'],
        'chapter': p['chapter_title'],
        'questions': rows.length,
      };
    } catch (e) {
      // do not leave an empty test behind
      await supabase.from('learning_tests').delete().eq('id', testId);
      rethrow;
    }
  }

  // ---------------------------------------------------------
  // UI
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SHIKHAR AI'),
        actions: [
          IconButton(
            tooltip: 'New chat',
            onPressed: sending
                ? null
                : () => setState(() => messages.clear()),
            icon: const Icon(Icons.add_comment_outlined),
          ),
        ],
      ),
      body: AppBackground(
        child: Column(
          children: [
            Expanded(
              child: messages.isEmpty
                  ? _welcome()
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      itemCount: messages.length + (sending ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == messages.length) return _typing();
                        return _bubble(messages[i]);
                      },
                    ),
            ),
            _inputBar(),
          ],
        ),
      ),
    );
  }

  Widget _welcome() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 10),
        Container(
          height: 56,
          width: 56,
          decoration: BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.auto_awesome, color: Colors.white),
        ),
        const SizedBox(height: 16),
        Text('SHIKHAR AI', style: AppFonts.heading(size: 26, weight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text(
          'App ka data pucho ya content banwao. Kuch bhi save karne se '
          'pehle main preview dikhaunga aur tumse "Save karun?" poochunga.',
          style: TextStyle(color: AppColors.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 22),
        const SectionLabel('TRY ASKING'),
        ...suggestions.map(
          (s) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              onTap: () => _send(s),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const Icon(Icons.north_east_rounded,
                      size: 16, color: AppColors.violet),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _typing() {
    return const Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: SizedBox(
          height: 22,
          width: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  Widget _bubble(_Msg m) {
    if (m.fromUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12, left: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: BorderRadius.circular(18),
          ),
          child: SelectableText(
            m.text,
            style: const TextStyle(color: Colors.white, height: 1.4),
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14, right: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlassCard(
              padding: const EdgeInsets.all(14),
              child: SelectableText(
                m.text,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  height: 1.5,
                ),
              ),
            ),
            if (m.proposal != null) ...[
              const SizedBox(height: 10),
              _proposalCard(m),
            ],
          ],
        ),
      ),
    );
  }

  Widget _proposalCard(_Msg m) {
    final p = m.proposal!;
    final isTest = p['type'] == 'add_test';

    return GlassCard(
      glow: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.fact_check_outlined,
                  color: AppColors.violet, size: 20),
              const SizedBox(width: 8),
              Text(
                isTest ? 'PREVIEW: NEW TEST' : 'PREVIEW: NEW TOPICS',
                style: const TextStyle(
                  color: AppColors.violet,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (isTest) ..._testPreview(p) else ..._topicsPreview(p),
          const SizedBox(height: 14),
          _actions(m),
        ],
      ),
    );
  }

  List<Widget> _topicsPreview(Map<String, dynamic> p) {
    final topics = (p['topics'] as List?) ?? [];

    return [
      Text(
        'Chapter: ${p['chapter_title']}',
        style: AppFonts.heading(size: 15),
      ),
      const SizedBox(height: 4),
      Text(
        '${topics.length} topics (draft)',
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
      ),
      const SizedBox(height: 8),
      ...topics.map((t) {
        final tm = Map<String, dynamic>.from(t as Map);
        return ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          collapsedShape: const Border(),
          title: Text(
            tm['title'].toString(),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          childrenPadding: const EdgeInsets.only(bottom: 10),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              tm['content'].toString(),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        );
      }),
    ];
  }

  List<Widget> _testPreview(Map<String, dynamic> p) {
    final qs = ((p['questions'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final mcq = qs.where((q) => q['type'] == 'mcq').length;
    final written = qs.length - mcq;

    return [
      Text(p['title'].toString(), style: AppFonts.heading(size: 15)),
      const SizedBox(height: 4),
      Text(
        '${p['subject_name']}'
        '${p['chapter_title'] != null ? ' • ${p['chapter_title']}' : ''}'
        ' • ${p['test_type']}',
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
      ),
      const SizedBox(height: 4),
      Text(
        '$mcq MCQ + $written written (draft)',
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
      ),
      const SizedBox(height: 8),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        shape: const Border(),
        collapsedShape: const Border(),
        title: const Text(
          'Check all questions and answers',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        childrenPadding: const EdgeInsets.only(bottom: 10),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < qs.length; i++) _questionPreview(i + 1, qs[i]),
        ],
      ),
    ];
  }

  Widget _questionPreview(int n, Map<String, dynamic> q) {
    final isMcq = q['type'] == 'mcq';
    final o = isMcq ? Map<String, dynamic>.from(q['options'] as Map) : null;
    final correct = (q['correct'] ?? '').toString();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            'Q$n. ${q['text']}  [${q['marks']}]',
            style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4),
          ),
          const SizedBox(height: 4),
          if (isMcq) ...[
            for (final k in ['a', 'b', 'c', 'd'])
              Text(
                '${k.toUpperCase()}. ${o![k]}${k == correct ? '   ✓ correct' : ''}',
                style: TextStyle(
                  color: k == correct
                      ? AppColors.success
                      : AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight:
                      k == correct ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
          ] else
            SelectableText(
              'Model answer: ${q['model_answer']}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.45,
              ),
            ),
        ],
      ),
    );
  }

  Widget _actions(_Msg m) {
    if (m.state == 'saved') {
      return const Row(
        children: [
          Icon(Icons.check_circle, color: AppColors.success, size: 18),
          SizedBox(width: 6),
          Text(
            'Saved as draft',
            style: TextStyle(
              color: AppColors.success,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    if (m.state == 'dismissed') {
      return const Text(
        'Cancelled, kuch save nahi hua.',
        style: TextStyle(color: AppColors.textSecondary),
      );
    }

    if (m.state == 'saving') {
      return const Row(
        children: [
          SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 10),
          Text('Saving...'),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: () => _confirmSave(m),
            child: const Text('Save karun?'),
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          onPressed: () => setState(() => m.state = 'dismissed'),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Widget _inputBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: inputController,
                minLines: 1,
                maxLines: 5,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  hintText: 'Kuch bhi pucho ya banwao...',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: IconButton(
                onPressed: sending ? null : _send,
                icon: const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
