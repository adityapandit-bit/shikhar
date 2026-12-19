import 'package:flutter/material.dart';

import '../../core/data/buddies.dart';
import '../../core/data/student_repository.dart';
import '../../core/state/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/study_theme.dart';
import '../../shared/ui.dart';

/// Six quick questions, same voice and paper as the rest of the app.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key, this.profile});

  final StudentProfile? profile;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  static const List<String> _classes = [
    '1st–5th',
    '6th',
    '7th',
    '8th',
    '9th',
    '10th',
    '11th',
    '12th',
  ];

  static const List<String> _boards = [
    'CBSE',
    'ICSE',
    'IB',
    'NIOS',
    'Maharashtra – MSBSHSE',
    'Madhya Pradesh – MPBSE',
    'Andhra Pradesh – BSEAP',
    'Assam – ASSEB',
    'Bihar – BSEB',
    'Gujarat – GSEB',
    'Karnataka – KSEAB',
    'Kerala – KBPE',
    'Punjab – PSEB',
    'Rajasthan – RBSE',
    'Tamil Nadu – TNSCERT',
    'Telangana – BSE',
    'Uttar Pradesh – UPMSP',
    'West Bengal – WBBSE',
  ];

  static const List<String> _mediums = [
    'English Medium',
    'Hindi Medium',
    'Urdu Medium',
  ];

  static const List<String> _roles = ['Student', 'Parent', 'Teacher'];

  final PageController _controller = PageController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  int _step = 0;
  bool _saving = false;

  String _role = 'Student';
  String _className = '';
  String _board = 'CBSE';
  String _medium = 'English Medium';
  String _buddy = 'arjun';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.profile?.name ?? '';
    _className = _guessClass(widget.profile?.className ?? '');
    _board = AppSettings.instance.board;
    _medium = AppSettings.instance.medium.contains('Medium')
        ? AppSettings.instance.medium
        : '${AppSettings.instance.medium} Medium';
    _buddy = AppSettings.instance.buddyId;
  }

  @override
  void dispose() {
    _controller.dispose();
    _nameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  static String _guessClass(String className) {
    final lower = className.toLowerCase();
    for (final option in _classes) {
      final digits = option.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.isNotEmpty && lower.contains(digits)) return option;
    }
    if (lower.contains('10')) return '10th';
    return '';
  }

  int get _total => 6;

  bool get _canContinue {
    switch (_step) {
      case 0:
        return _nameController.text.trim().isNotEmpty;
      case 2:
        return _className.isNotEmpty;
      default:
        return true;
    }
  }

  void _next() {
    if (_step >= _total - 1) {
      _finish();
      return;
    }

    setState(() => _step += 1);
    _controller.animateToPage(
      _step,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).maybePop(false);
      return;
    }

    setState(() => _step -= 1);
    _controller.animateToPage(
      _step,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);

    final name = _nameController.text.trim();

    if (name.isNotEmpty && name != (widget.profile?.name ?? '')) {
      try {
        await StudentRepository.saveName(name);
      } catch (_) {
        // A failed write must not trap the student in onboarding.
      }
    }

    AppSettings.instance.rememberOnboarding(
      buddyId: _buddy,
      board: _board,
      medium: _medium,
    );

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return Scaffold(
      backgroundColor: palette.paper,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: _back,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TrackBar(
                        value: (_step + 1) / _total,
                        height: 4,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: _saving ? null : _finish,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 0),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Skip',
                        style: AppFonts.body(size: 12.5, color: palette.body),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _controller,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _nameStep(palette),
                    _roleStep(palette),
                    _classStep(palette),
                    _boardStep(palette),
                    _mediumStep(palette),
                    _buddyStep(palette),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  children: [
                    if (_step == 3)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          'You can change all of this later in Profile.',
                          style: AppFonts.body(size: 11.5, color: palette.muted),
                        ),
                      ),
                    GradientButton(
                      label: _step == _total - 1
                          ? 'Start learning'
                          : _step == 0
                              ? 'Continue'
                              : 'Continue',
                      icon: _step == _total - 1
                          ? Icons.arrow_forward_rounded
                          : null,
                      isLoading: _saving,
                      onPressed: _canContinue && !_saving ? _next : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- steps ---------------------------------------------------------------

  Widget _frame({
    required String title,
    String? subtitle,
    required List<Widget> children,
  }) {
    final palette = StudyTheme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
      children: [
        Text(
          title,
          style: AppFonts.display(size: 30, color: palette.ink),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: AppFonts.body(size: 13.5, color: palette.body),
          ),
        ],
        const SizedBox(height: 24),
        ...children,
      ],
    );
  }

  Widget _option({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    String? helper,
    IconData? icon,
    String? badge,
  }) {
    final palette = StudyTheme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: selected ? palette.accentSoft : palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? palette.accent : palette.hairline,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 18,
                  color: selected ? palette.accent : palette.body,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppFonts.heading(
                        size: 14.5,
                        color: palette.ink,
                        weight: FontWeight.w600,
                      ),
                    ),
                    if (helper != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        helper,
                        style: AppFonts.body(size: 11.5, color: palette.body),
                      ),
                    ],
                  ],
                ),
              ),
              if (badge != null) ...[
                TagPill(
                  text: badge,
                  color: palette.amber,
                  background: palette.amberSoft,
                  dense: true,
                ),
                const SizedBox(width: 8),
              ],
              if (selected)
                Icon(Icons.check_circle_rounded, size: 19, color: palette.accent),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nameStep(Palette palette) {
    return _frame(
      title: 'First, tell us your name?',
      subtitle: 'Your teacher sees this on the leaderboard and in reports.',
      children: [
        TextField(
          controller: _nameController,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() {}),
          style: AppFonts.heading(size: 16, color: palette.ink),
          decoration: const InputDecoration(
            hintText: 'adityapandit',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          widget.profile?.email ?? '',
          style: AppFonts.body(size: 12, color: palette.muted),
        ),
      ],
    );
  }

  Widget _roleStep(Palette palette) {
    return _frame(
      title: 'Tell us who you are',
      subtitle: 'Parents and teachers get a different view of the same school.',
      children: [
        for (final role in _roles)
          _option(
            label: role,
            selected: _role == role,
            onTap: () => setState(() => _role = role),
            helper: role == 'Student'
                ? 'Learn, practise and climb the levels'
                : role == 'Parent'
                    ? 'See your child’s progress and attendance'
                    : 'Publish chapters, papers and notes',
          ),
        if (_role != 'Student')
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'You are signed in with a student account, so we will continue '
              'as a student. Ask your school for a $role login next term.',
              style: AppFonts.body(size: 11.5, color: palette.amber),
            ),
          ),
      ],
    );
  }

  Widget _classStep(Palette palette) {
    final locked = widget.profile?.hasClass ?? false;

    return _frame(
      title: "What's your class?",
      subtitle: locked
          ? 'Your teacher has set ${widget.profile?.className}. '
              'Only they can change it.'
          : 'Pick your class so we can show the right books.',
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final option in _classes)
              SizedBox(
                width: (MediaQuery.of(context).size.width - 44 - 30) / 4,
                child: InkWell(
                  onTap: () => setState(() => _className = option),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _className == option
                          ? palette.accent
                          : palette.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _className == option
                            ? palette.accent
                            : palette.hairline,
                      ),
                    ),
                    child: Text(
                      option,
                      style: AppFonts.heading(
                        size: 12.5,
                        color: _className == option ? Colors.white : palette.ink,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _boardStep(Palette palette) {
    final query = _query.trim().toLowerCase();
    final boards = _boards
        .where((board) => query.isEmpty || board.toLowerCase().contains(query))
        .toList();

    return _frame(
      title: "What's your board?",
      subtitle: 'We match syllabus, paper pattern and marking scheme.',
      children: [
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _query = value),
          style: AppFonts.body(size: 13.5, color: palette.ink),
          decoration: const InputDecoration(
            hintText: 'Search your board or state',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 18),
        const SectionLabel('BOARDS'),
        for (final board in boards)
          _option(
            label: board,
            selected: _board == board,
            onTap: () => setState(() => _board = board),
          ),
        if (boards.isEmpty)
          Text(
            'No board matches "$_query". You can change it later in Profile.',
            style: AppFonts.body(size: 12.5, color: palette.body),
          ),
      ],
    );
  }

  Widget _mediumStep(Palette palette) {
    return _frame(
      title: 'Please select your education medium',
      subtitle: 'Questions and notes are written in this language.',
      children: [
        for (final medium in _mediums)
          _option(
            label: medium,
            selected: _medium == medium,
            onTap: () => setState(() => _medium = medium),
          ),
      ],
    );
  }

  Widget _buddyStep(Palette palette) {
    return _frame(
      title: 'Choose your AI buddy',
      subtitle: 'One companion for doubts, revision and pep talks.',
      children: [
        for (final buddy in buddies)
          _option(
            label: '${buddy.name} · ${buddy.role}',
            helper: buddy.tagline,
            icon: buddy.icon,
            selected: _buddy == buddy.id,
            onTap: () => setState(() => _buddy = buddy.id),
          ),
        const SizedBox(height: 6),
        Text(
          'You can switch buddies any time from your profile.',
          style: AppFonts.body(size: 11.5, color: palette.muted),
        ),
      ],
    );
  }
}
