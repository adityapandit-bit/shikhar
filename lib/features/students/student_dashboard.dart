import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/auth_gate.dart';
import '../../core/curriculum/curriculum_models.dart';
import '../../core/curriculum/curriculum_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/subject_style.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../profile/profile_screen.dart';
import 'student_library.dart';
import 'student_tests.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  SupabaseClient get _supabase => Supabase.instance.client;

  bool _loading = true;
  String? _error;

  String _name = '';
  String _email = '';
  String _programme = 'Not assigned';
  bool _hasProgramme = false;
  bool _programmeRecognised = false;
  List<SubjectManifestEntry> _packManifest = const [];
  bool _active = true;

  int _testsDone = 0;
  int? _bestScorePercent;
  int _progressPercent = 0;
  int _totalPublishedTests = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw Exception('No active session. Please sign in again.');
      }

      final data = await _supabase
          .from('profiles')
          .select(
            'email, full_name, is_active, assigned_class_id, learning_classes(name)',
          )
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        throw Exception('Profile not found. Contact your administrator.');
      }

      final classId = data['assigned_class_id']?.toString();
      final classData = data['learning_classes'];
      final hasProgramme = classId != null && classId.isNotEmpty;
      String? className;
      if (classData is Map && classData['name'] != null) {
        className = classData['name'].toString();
      }
      final programmeKey = await CurriculumRepository.programmeKeyForClassName(
        className,
      );
      // Bundled packs are strictly scoped to the assigned programme.
      final packManifest = programmeKey == null
          ? const <SubjectManifestEntry>[]
          : await CurriculumRepository.instance.loadManifest(
              programme: programmeKey,
            );

      var testsDone = 0;
      int? bestScore;
      var progressPercent = 0;
      var totalPublished = 0;

      try {
        final attemptsRaw = await _supabase
            .from('test_attempts')
            .select('test_id, mcq_score, mcq_total')
            .eq('student_id', user.id);

        final attempts = List<Map<String, dynamic>>.from(attemptsRaw);
        final completedTestIds = <String>{};

        for (final a in attempts) {
          final tid = a['test_id']?.toString();
          if (tid != null) completedTestIds.add(tid);

          final total = (a['mcq_total'] as num?)?.toInt() ?? 0;
          if (total > 0) {
            final score = (a['mcq_score'] as num?)?.toInt() ?? 0;
            final pct = AppFormatters.scorePercent(score, total);
            if (bestScore == null || pct > bestScore) {
              bestScore = pct;
            }
          }
        }

        testsDone = completedTestIds.length;

        if (hasProgramme) {
          final subjectRows = List<Map<String, dynamic>>.from(
            await _supabase
                .from('learning_subjects')
                .select('id')
                .eq('class_id', classId)
                .eq('is_active', true),
          );
          final subjectIds =
              subjectRows.map((e) => e['id'].toString()).toList();

          if (subjectIds.isNotEmpty) {
            final publishedRows = List<Map<String, dynamic>>.from(
              await _supabase
                  .from('learning_tests')
                  .select('id')
                  .eq('is_published', true)
                  .inFilter('subject_id', subjectIds),
            );
            final publishedIds =
                publishedRows.map((e) => e['id'].toString()).toSet();
            totalPublished = publishedIds.length;

            if (totalPublished > 0) {
              final doneInProgramme = completedTestIds
                  .where(publishedIds.contains)
                  .length;
              progressPercent = AppFormatters.scorePercent(
                doneInProgramme,
                totalPublished,
              );
            }
          }
        }
      } catch (_) {
        // Keep dashboard accessible even if stats query fails.
      }

      if (!mounted) return;

      setState(() {
        _name = (data['full_name'] ?? '').toString().trim();
        _email = (data['email'] ?? user.email ?? '').toString();
        _active = data['is_active'] == true;
        _hasProgramme = hasProgramme;
        _programmeRecognised = programmeKey != null;
        _packManifest = packManifest;
        _programme = hasProgramme && className != null
            ? className
            : (hasProgramme ? 'My Programme' : 'Not assigned');
        _testsDone = testsDone;
        _bestScorePercent = bestScore;
        _progressPercent = progressPercent;
        _totalPublishedTests = totalPublished;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppFormatters.friendlyError(e);
        _loading = false;
      });
    }
  }

  Future<void> _logout({bool askConfirmation = true}) async {
    if (askConfirmation) {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Sign out?',
        message: 'Are you sure you want to sign out of SHIKHAR?',
        confirmLabel: 'Sign out',
        destructive: true,
      );
      if (!confirmed || !mounted) return;
    }

    await _supabase.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const AuthGate()),
      (route) => false,
    );
  }

  bool get _canOpen => _active;

  Future<void> _openStudy({String? subjectKey}) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => StudentClassesScreen(initialSubjectKey: subjectKey),
      ),
    );
    if (mounted) _loadProfile();
  }

  Future<void> _openTests() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const StudentTestsHome()),
    );
    if (mounted) _loadProfile();
  }

  void _showBlockedOrUnassigned() {
    if (!_active) {
      showAppSnackBar(
        context,
        'Your account is currently blocked. Please contact your administrator.',
        isError: true,
      );
      return;
    }
    showAppSnackBar(
      context,
      'Your programme is not assigned yet. Contact your administrator.',
    );
  }

  void _showResetHelp() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset progress request'),
        content: Text(
          'Need a test attempt cleared?\n\n'
          'Share your account email ($_email) and the test name with your teacher or school administrator. '
          'They can reset individual attempts directly from Progress & Reports.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: _email));
              Navigator.pop(dialogContext);
              showAppSnackBar(context, 'Email copied to clipboard');
            },
            child: const Text('Copy email'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _showAccountHelp() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Account details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow('Name', _name.isEmpty ? 'Not set' : _name),
            const SizedBox(height: 8),
            _infoRow('Email', _email.isEmpty ? 'Not set' : _email),
            const SizedBox(height: 8),
            _infoRow('Programme', _programme),
            const SizedBox(height: 8),
            _infoRow('Status', _active ? 'Active' : 'Blocked'),
            const SizedBox(height: 14),
            const Text(
              'If your name, programme, or account status is incorrect, please contact your school administrator.',
              style: TextStyle(fontSize: 12.5, height: 1.45),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: _email));
              Navigator.pop(dialogContext);
              showAppSnackBar(context, 'Email copied to clipboard');
            },
            child: const Text('Copy email'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 86,
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _name.isEmpty ? 'Student' : _name;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? ErrorStateView(
                      title: 'Could not load profile',
                      message: _error!,
                      onRetry: _loadProfile,
                      secondaryLabel: 'Sign out',
                      onSecondary: () => _logout(askConfirmation: false),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadProfile,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                        children: [
                          _topBar(),
                          const SizedBox(height: 26),
                          Text(
                            'Hi, $displayName',
                            style: AppFonts.heading(
                              size: 29,
                              weight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Choose what you want to do today.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 18),
                          _dailyQuoteCard(),
                          const SizedBox(height: 16),
                          _profileCard(),
                          const SizedBox(height: 24),
                          const SectionLabel('SUBJECT SECTIONS'),
                          _subjectsShelf(),
                          const SizedBox(height: 24),
                          const SectionLabel('START LEARNING'),
                          _mainActions(),
                          const SizedBox(height: 26),
                          const SectionLabel('PERSONAL DASHBOARD'),
                          _progressGrid(),
                          const SizedBox(height: 20),
                          _secondaryCard(
                            title: 'Reset progress request',
                            subtitle:
                                'Need a test attempt cleared? See how to request a reset.',
                            icon: Icons.restart_alt_rounded,
                            color: AppColors.warning,
                            onTap: _showResetHelp,
                          ),
                          _secondaryCard(
                            title: 'Account help',
                            subtitle:
                                'View your profile details or contact admin for changes.',
                            icon: Icons.support_agent_rounded,
                            color: AppColors.violet,
                            onTap: _showAccountHelp,
                          ),
                          const SizedBox(height: 24),
                          const AppFooter(),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          name: _name,
          email: _email,
          roleLabel: 'Student',
          programme: _hasProgramme ? _programme : null,
          isActive: _active,
          onSignOut: _logout,
        ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        const AppBrandMark(size: 44, radius: 14),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'SHIKHAR',
            style: AppFonts.heading(size: 18, letterSpacing: 1.4),
          ),
        ),
        AppTopIconButton(
          icon: Icons.refresh_rounded,
          tooltip: 'Refresh',
          onTap: _loadProfile,
        ),
        const SizedBox(width: 8),
        AppTopIconButton(
          icon: Icons.person_outline_rounded,
          tooltip: 'Profile',
          onTap: _openProfile,
        ),
        const SizedBox(width: 8),
        AppTopIconButton(
          icon: Icons.logout_rounded,
          tooltip: 'Sign out',
          onTap: _logout,
        ),
      ],
    );
  }

  Widget _profileCard() {
    final statusColor = _active ? AppColors.success : AppColors.danger;

    return GlassCard(
      glow: true,
      child: Row(
        children: [
          AvatarBadge(
            name: _name,
            fallback: _email,
            size: 56,
            radius: 17,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _name.isEmpty ? 'Student Profile' : _name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.heading(size: 17),
                ),
                const SizedBox(height: 3),
                Text(
                  _email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StatusBadge(
                      label: _programme,
                      color:
                          _hasProgramme ? AppColors.violet : AppColors.warning,
                    ),
                    StatusBadge(
                      label: _active ? 'Active' : 'Blocked',
                      color: statusColor,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dailyQuoteCard() {
    final quote = CurriculumRepository.quoteForToday();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFF1F8A70).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.spa_outlined,
              color: Color(0xFF1F8A70),
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quote.text,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    fontStyle: FontStyle.italic,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  quote.author,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _subjectsShelf() {
    final packs = _packManifest;

    if (!_hasProgramme || packs.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.lock_outline_rounded,
              color: _hasProgramme ? AppColors.warning : AppColors.textMuted,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _hasProgramme
                    ? (_programmeRecognised
                        ? 'No bundled study pack is linked to your assigned programme yet. Your administrator can publish one from Curriculum Packs.'
                        : 'Your assigned programme is not recognised as a bundled SHIKHAR programme yet. Ask your administrator to assign Class 6-10 or NDA.')
                    : 'Your programme is not assigned yet. Once assigned, your bundled subjects will appear here.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.6,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 128,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: packs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 11),
        itemBuilder: (context, index) {
          final pack = packs[index];
          final style = SubjectStyle.resolve(pack.canonicalSubject);
          return SizedBox(
            width: 146,
            child: GlassCard(
              padding: const EdgeInsets.all(14),
              radius: 18,
              onTap: _canOpen
                  ? () => _openStudy(subjectKey: pack.canonicalSubject)
                  : _showBlockedOrUnassigned,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          gradient: style.gradient,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(style.icon, color: Colors.white, size: 20),
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: style.accent.withValues(alpha: 0.65),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        style.shortName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.heading(size: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${pack.chapterCount} ch · ${pack.testCount} tests',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10.6,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _mainActions() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 520;
        final cards = [
          _bigAction(
            title: 'Study',
            subtitle: 'All 5 subjects, deep notes & resources',
            icon: Icons.menu_book_outlined,
            onTap: _canOpen ? () => _openStudy() : _showBlockedOrUnassigned,
          ),
          _bigAction(
            title: 'Test Corner',
            subtitle: _totalPublishedTests > 0
                ? '$_totalPublishedTests school test${_totalPublishedTests == 1 ? '' : 's'} + 405 practice'
                : '405 chapter tests (MCQ & written)',
            icon: Icons.assignment_outlined,
            onTap: _canOpen ? _openTests : _showBlockedOrUnassigned,
          ),
        ];

        if (wide) {
          return Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 12),
              Expanded(child: cards[1]),
            ],
          );
        }

        return Column(
          children: [
            cards[0],
            const SizedBox(height: 12),
            cards[1],
          ],
        );
      },
    );
  }

  Widget _bigAction({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              gradient: _canOpen
                  ? AppGradients.primary
                  : const LinearGradient(
                      colors: [Color(0xFFCFCDE0), Color(0xFFCFCDE0)],
                    ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: Colors.white, size: 25),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppFonts.heading(size: 18)),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios_rounded,
            color: AppColors.textMuted,
            size: 16,
          ),
        ],
      ),
    );
  }

  Widget _progressGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 330;
        final wide = constraints.maxWidth > 520;

        return GridView.count(
          crossAxisCount: narrow ? 2 : 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: wide ? 1.35 : (narrow ? 1.25 : 0.92),
          children: [
            StatCard(
              title: 'Tests Done',
              value: _testsDone.toString(),
              icon: Icons.check_circle_outline,
              accent: AppColors.success,
            ),
            StatCard(
              title: 'Best Score',
              value: _bestScorePercent == null ? '–' : '$_bestScorePercent%',
              icon: Icons.emoji_events_outlined,
              accent: AppColors.warning,
            ),
            StatCard(
              title: 'Progress',
              value: '$_progressPercent%',
              icon: Icons.insights_outlined,
              accent: AppColors.violet,
            ),
          ],
        );
      },
    );
  }

  Widget _secondaryCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: onTap,
        child: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppFonts.heading(size: 15)),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppColors.textMuted,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }
}
