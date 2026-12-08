import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';

enum _ProposalState { pending, saving, saved, dismissed }

class _ChatMessage {
  final bool fromUser;
  final bool isError;
  final String text;
  final Map<String, dynamic>? proposal;
  _ProposalState state = _ProposalState.pending;

  _ChatMessage({
    required this.fromUser,
    required this.text,
    this.isError = false,
    this.proposal,
  });
}

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  SupabaseClient get _supabase => Supabase.instance.client;

  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  final List<_ChatMessage> _messages = [];
  bool _sending = false;

  static const List<String> _suggestions = [
    'How many draft chapters are in Maths for my assigned programme?',
    'Which chapters do not have a practice test yet?',
    'Write 4 lesson topics for Polynomials',
    'Create a Polynomials practice test: 10 MCQ + 5 written',
  ];

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _startNewChat() async {
    if (_sending || _messages.isEmpty) return;

    final hasPending = _messages.any(
      (m) => m.proposal != null && m.state == _ProposalState.pending,
    );

    if (hasPending) {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Start a new chat?',
        message:
            'You have an unsaved AI draft in this conversation. Clearing it will discard the preview.',
        confirmLabel: 'Clear chat',
        destructive: true,
      );
      if (!confirmed || !mounted) return;
    }

    setState(() => _messages.clear());
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty || _sending) return;

    setState(() {
      _messages.add(_ChatMessage(fromUser: true, text: text));
      _sending = true;
      _inputController.clear();
    });
    _scrollDown();

    try {
      // Exclude local error bubbles so the assistant never sees synthetic errors.
      final history = _messages
          .where((m) => !m.isError && m.text.trim().isNotEmpty)
          .map(
            (m) => {
              'role': m.fromUser ? 'user' : 'assistant',
              'text': m.text,
            },
          )
          .toList();

      final res = await _supabase.functions.invoke(
        'shikhar-ai',
        body: {'messages': history},
      );

      final data = res.data;
      if (data is! Map) {
        throw Exception('Unexpected reply from server.');
      }
      if (data['error'] != null) {
        throw Exception(data['error'].toString());
      }

      final proposal = data['proposal'] is Map
          ? Map<String, dynamic>.from(data['proposal'] as Map)
          : null;
      final reply = (data['reply'] ?? '').toString().trim();

      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            fromUser: false,
            text: reply.isEmpty && proposal != null
                ? 'Here is a draft preview ready for your review.'
                : reply,
            proposal: proposal,
          ),
        );
        _sending = false;
      });
    } on FunctionException catch (e) {
      final details = e.details;
      final message = details is Map && details['error'] != null
          ? details['error'].toString()
          : 'Server error (${e.status}). Please try again.';
      _addError(message);
    } catch (e) {
      _addError(AppFormatters.friendlyError(e));
    }

    _scrollDown();
  }

  void _addError(String msg) {
    if (!mounted) return;
    setState(() {
      _messages.add(
        _ChatMessage(
          fromUser: false,
          isError: true,
          text: msg,
        ),
      );
      _sending = false;
    });
  }

  // ---------------------------------------------------------
  // SAVE PROPOSAL AS DRAFT (ONLY AFTER ADMIN CONFIRMS)
  // ---------------------------------------------------------

  Future<void> _confirmSave(_ChatMessage msg) async {
    final proposal = msg.proposal;
    if (proposal == null || msg.state != _ProposalState.pending) return;

    final summary = (proposal['summary'] ?? '').toString().trim();
    final ok = await showConfirmDialog(
      context,
      title: 'Save as draft?',
      message: '${summary.isNotEmpty ? '$summary\n\n' : ''}'
          'Everything will be saved as a DRAFT. Students will only see it after you publish it.',
      confirmLabel: 'Save draft',
    );
    if (!ok || !mounted) return;

    setState(() => msg.state = _ProposalState.saving);

    try {
      final type = proposal['type']?.toString();
      final Map<String, dynamic> details;
      final String destination;

      if (type == 'add_topics') {
        details = await _saveTopics(proposal);
        destination = 'Lesson Topics';
      } else if (type == 'add_test') {
        details = await _saveTest(proposal);
        destination = 'Test Corner';
      } else {
        throw Exception('Unsupported proposal type: $type');
      }

      final adminId = _supabase.auth.currentUser?.id;

      var auditFailed = false;
      try {
        // ai_audit_log.admin_id is NOT NULL — skip the insert rather than
        // fail the whole save when there is no signed-in admin id.
        if (adminId == null) {
          auditFailed = true;
        } else {
          await _supabase.from('ai_audit_log').insert({
            'admin_id': adminId,
            'action': type,
            'summary': summary,
            'details': details,
          });
        }
      } catch (_) {
        auditFailed = true;
      }

      if (!mounted) return;
      setState(() => msg.state = _ProposalState.saved);
      showAppSnackBar(
        context,
        auditFailed
            ? 'Saved as draft in $destination (audit log write skipped).'
            : 'Saved as draft. Review and publish in $destination.',
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => msg.state = _ProposalState.pending);
      showAppSnackBar(
        context,
        'Save failed: ${AppFormatters.friendlyError(e)}',
        isError: true,
      );
    }
  }

  List<Map<String, dynamic>> _mapList(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Map<String, dynamic> _mapOrEmpty(Object? raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
  }

  Future<Map<String, dynamic>> _saveTopics(Map<String, dynamic> p) async {
    final chapterId = p['chapter_id'];
    if (chapterId == null) {
      throw Exception('Missing chapter_id in AI proposal.');
    }

    final topics = _mapList(p['topics']);
    if (topics.isEmpty) {
      throw Exception('The AI proposal contains no topics to save.');
    }

    final existing = List<Map<String, dynamic>>.from(
      await _supabase
          .from('learning_topics')
          .select('topic_order')
          .eq('chapter_id', chapterId),
    );
    final nextOrder = AppFormatters.nextOrderNumber(existing, 'topic_order');

    final rows = <Map<String, dynamic>>[];
    for (var i = 0; i < topics.length; i++) {
      final title = (topics[i]['title'] ?? '').toString().trim();
      final content = (topics[i]['content'] ?? '').toString().trim();
      if (title.isEmpty) continue;
      rows.add({
        'chapter_id': chapterId,
        'title': title,
        'content': content,
        'topic_order': nextOrder + rows.length,
        'is_published': false,
      });
    }

    if (rows.isEmpty) {
      throw Exception('No valid topic titles found in proposal.');
    }

    await _supabase.from('learning_topics').insert(rows);

    return {
      'chapter_id': chapterId,
      'chapter_title': p['chapter_title'],
      'topic_titles': rows.map((t) => t['title']).toList(),
    };
  }

  Future<Map<String, dynamic>> _saveTest(Map<String, dynamic> p) async {
    final subjectId = p['subject_id'];
    final title = (p['title'] ?? '').toString().trim();
    if (subjectId == null || title.isEmpty) {
      throw Exception('Missing subject or title in AI test proposal.');
    }

    final questions = _mapList(p['questions']);
    if (questions.isEmpty) {
      throw Exception('The AI test proposal contains no questions.');
    }

    final test = await _supabase
        .from('learning_tests')
        .insert({
          'subject_id': subjectId,
          'chapter_id': p['chapter_id'],
          'title': title,
          'description': (p['description'] ?? '').toString().trim(),
          'test_type': (p['test_type'] ?? 'practice').toString().trim(),
          'is_published': false,
        })
        .select('id')
        .single();

    final testId = test['id'];

    try {
      final rows = <Map<String, dynamic>>[];
      for (var i = 0; i < questions.length; i++) {
        final q = questions[i];
        final isMcq = q['type']?.toString().toLowerCase() == 'mcq';
        final options = isMcq ? _mapOrEmpty(q['options']) : const <String, dynamic>{};
        final correct =
            isMcq ? AppFormatters.normalizeMcqOption(q['correct']) : null;

        rows.add({
          'test_id': testId,
          'question_type': isMcq ? 'mcq' : 'written',
          'question_text': (q['text'] ?? '').toString().trim(),
          'question_order': i + 1,
          'option_a': isMcq ? (options['a'] ?? '').toString() : null,
          'option_b': isMcq ? (options['b'] ?? '').toString() : null,
          'option_c': isMcq ? (options['c'] ?? '').toString() : null,
          'option_d': isMcq ? (options['d'] ?? '').toString() : null,
          'correct_option': correct,
          'model_answer':
              isMcq ? null : (q['model_answer'] ?? '').toString().trim(),
          'marks': AppFormatters.parseMarks(q['marks']),
        });
      }

      await _supabase.from('test_questions').insert(rows);

      return {
        'test_id': testId,
        'title': title,
        'subject': p['subject_name'],
        'chapter': p['chapter_title'],
        'questions': rows.length,
      };
    } catch (_) {
      // Do not leave an empty orphan test behind.
      try {
        await _supabase.from('learning_tests').delete().eq('id', testId);
      } catch (_) {}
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
            onPressed: _sending || _messages.isEmpty ? null : _startNewChat,
            icon: const Icon(Icons.add_comment_outlined),
          ),
        ],
      ),
      body: AppBackground(
        child: Column(
          children: [
            Expanded(
              child: _messages.isEmpty
                  ? _welcome()
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      itemCount: _messages.length + (_sending ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == _messages.length) return _typing();
                        return _bubble(_messages[i]);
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
        const SizedBox(height: 8),
        const Align(
          alignment: Alignment.centerLeft,
          child: AppBrandMark(
            size: 56,
            radius: 18,
            icon: Icons.auto_awesome,
            glow: true,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'SHIKHAR AI',
          style: AppFonts.heading(size: 26, weight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          'Query your syllabus data or generate draft topics and tests. Every change is shown as a preview first and only saved as a draft after you confirm.',
          style: TextStyle(color: AppColors.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 24),
        const SectionLabel('TRY ASKING'),
        ..._suggestions.map(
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
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.north_east_rounded,
                    size: 16,
                    color: AppColors.violet,
                  ),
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
        child: GlassCard(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          radius: 16,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 16,
                width: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 10),
              Text(
                'Thinking...',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bubble(_ChatMessage m) {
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
            style: const TextStyle(color: Colors.white, height: 1.45),
          ),
        ),
      );
    }

    if (m.isError) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 14, right: 24),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.danger.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.danger.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.danger,
                size: 18,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: SelectableText(
                  m.text,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14, right: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.text.isNotEmpty)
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

  Widget _proposalCard(_ChatMessage m) {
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
              const Icon(
                Icons.fact_check_outlined,
                color: AppColors.violet,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                isTest ? 'PREVIEW: NEW TEST' : 'PREVIEW: NEW TOPICS',
                style: const TextStyle(
                  color: AppColors.violet,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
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
    final topics = _mapList(p['topics']);

    return [
      Text(
        'Chapter: ${p['chapter_title'] ?? 'Untitled chapter'}',
        style: AppFonts.heading(size: 15),
      ),
      const SizedBox(height: 4),
      Text(
        '${topics.length} topic${topics.length == 1 ? '' : 's'} (draft)',
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
      ),
      const SizedBox(height: 8),
      ...topics.map(
        (tm) => ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          collapsedShape: const Border(),
          title: Text(
            (tm['title'] ?? 'Untitled topic').toString(),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          childrenPadding: const EdgeInsets.only(bottom: 10),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              (tm['content'] ?? '').toString(),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _testPreview(Map<String, dynamic> p) {
    final qs = _mapList(p['questions']);
    final mcq =
        qs.where((q) => q['type']?.toString().toLowerCase() == 'mcq').length;
    final written = qs.length - mcq;

    return [
      Text(
        (p['title'] ?? 'Untitled test').toString(),
        style: AppFonts.heading(size: 15),
      ),
      const SizedBox(height: 4),
      Text(
        '${p['subject_name'] ?? 'Subject'}'
        '${p['chapter_title'] != null ? ' • ${p['chapter_title']}' : ''}'
        ' • ${AppFormatters.formatTestType(p['test_type'])}',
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
          'Review all questions and answers',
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
    final isMcq = q['type']?.toString().toLowerCase() == 'mcq';
    final options = isMcq ? _mapOrEmpty(q['options']) : const <String, dynamic>{};
    final correct = AppFormatters.normalizeMcqOption(q['correct']);
    final marks = AppFormatters.parseMarks(q['marks']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            'Q$n. ${q['text'] ?? ''}  [$marks mark${marks == 1 ? '' : 's'}]',
            style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4),
          ),
          const SizedBox(height: 4),
          if (isMcq) ...[
            for (final k in const ['a', 'b', 'c', 'd'])
              Text(
                '${k.toUpperCase()}. ${options[k] ?? ''}${k == correct ? '  ✓ correct' : ''}',
                style: TextStyle(
                  color: k == correct
                      ? AppColors.success
                      : AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: k == correct ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
          ] else
            SelectableText(
              'Model answer: ${q['model_answer'] ?? 'None provided'}',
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

  Widget _actions(_ChatMessage m) {
    switch (m.state) {
      case _ProposalState.saved:
        return const StatusBadge(
          label: 'Saved as draft',
          color: AppColors.success,
          icon: Icons.check_circle_rounded,
        );
      case _ProposalState.dismissed:
        return const Text(
          'Discarded — nothing was saved.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        );
      case _ProposalState.saving:
        return const Row(
          children: [
            SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text('Saving draft...'),
          ],
        );
      case _ProposalState.pending:
        return Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _confirmSave(m),
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('Save as draft'),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: () =>
                  setState(() => m.state = _ProposalState.dismissed),
              child: const Text('Discard'),
            ),
          ],
        );
    }
  }

  Widget _inputBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _inputController,
                minLines: 1,
                maxLines: 5,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  hintText: 'Ask a question or generate draft content...',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                gradient: _sending
                    ? const LinearGradient(
                        colors: [Color(0xFFCFCDE0), Color(0xFFCFCDE0)],
                      )
                    : AppGradients.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: IconButton(
                tooltip: 'Send',
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
