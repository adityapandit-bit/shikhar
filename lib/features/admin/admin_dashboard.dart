import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/auth_gate.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../ai/ai_assistant_screen.dart';
import '../profile/profile_screen.dart';
import 'chapter_management_screen.dart';
import 'curriculum_pack_screen.dart';
import 'progress_reports_screen.dart';
import 'resource_management_screen.dart';
import 'student_management_screen.dart';
import 'teacher_whiteboard_screen.dart';
import 'test_management_screen.dart';
import 'topic_management_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  SupabaseClient get _supabase => Supabase.instance.client;

  bool _loadingStats = true;
  int? _students;
  int? _unassignedStudents;
  int? _classes;
  int? _subjects;
  int? _chapters;
  int? _draftTests;
  int? _attempts;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<List<Map<String, dynamic>>?> _fetchRows(
    String table,
    String columns, {
    String? eqField,
    Object? eqValue,
  }) async {
    try {
      final query = _supabase.from(table).select(columns);
      final data =
          eqField != null ? await query.eq(eqField, eqValue!) : await query;
      return List<Map<String, dynamic>>.from(data);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadStats() async {
    if (mounted) setState(() => _loadingStats = true);

    final results = await Future.wait([
      _fetchRows(
        'profiles',
        'id, assigned_class_id',
        eqField: 'role',
        eqValue: 'student',
      ),
      _fetchRows('learning_classes', 'id'),
      _fetchRows('learning_subjects', 'id'),
      _fetchRows('learning_chapters', 'id'),
      _fetchRows('learning_tests', 'id, is_published'),
      _fetchRows('test_attempts', 'id'),
    ]);

    if (!mounted) return;

    final studentRows = results[0];
    final testRows = results[4];

    setState(() {
      _students = studentRows?.length;
      _unassignedStudents = studentRows
          ?.where((row) => row['assigned_class_id'] == null)
          .length;
      _classes = results[1]?.length;
      _subjects = results[2]?.length;
      _chapters = results[3]?.length;
      _draftTests = testRows
          ?.where((row) => row['is_published'] != true)
          .length;
      _attempts = results[5]?.length;
      _loadingStats = false;
    });
  }

  String _fmt(int? value) {
    if (_loadingStats || value == null) return '–';
    return value.toString();
  }

  Future<void> _logout() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message: 'You will need to sign in again to access the admin console.',
      confirmLabel: 'Sign out',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    await _supabase.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const AuthGate()),
      (route) => false,
    );
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          name: '',
          email: _supabase.auth.currentUser?.email ?? '',
          roleLabel: 'Administrator',
          onSignOut: _logout,
        ),
      ),
    );
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (mounted) _loadStats();
  }

  @override
  Widget build(BuildContext context) {
    final adminEmail = _supabase.auth.currentUser?.email ?? '';

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.violet,
            onRefresh: _loadStats,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
              children: [
                Row(
                  children: [
                    const AppBrandMark(
                      size: 44,
                      radius: 14,
                      icon: Icons.admin_panel_settings_outlined,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SHIKHAR ADMIN',
                            style: AppFonts.heading(
                              size: 15.5,
                              letterSpacing: 0.6,
                            ),
                          ),
                          Text(
                            adminEmail.isEmpty
                                ? 'Manage learning, students and tests'
                                : adminEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppTopIconButton(
                      icon: Icons.refresh_rounded,
                      tooltip: 'Refresh stats',
                      onTap: _loadStats,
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
                ),
                const SizedBox(height: 24),
                Text(
                  'Dashboard',
                  style: AppFonts.heading(size: 28, weight: FontWeight.w800),
                ),
                const SizedBox(height: 5),
                Text(
                  'Everything organised in one place.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth > 650 ? 4 : 2;
                    return GridView.count(
                      crossAxisCount: columns,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.25,
                      children: [
                        StatCard(
                          title: 'Students',
                          value: _fmt(_students),
                          icon: Icons.people_alt_outlined,
                          accent: AppColors.primary,
                        ),
                        StatCard(
                          title: 'Programmes',
                          value: _fmt(_classes),
                          icon: Icons.school_outlined,
                          accent: AppColors.violet,
                        ),
                        StatCard(
                          title: 'Subjects',
                          value: _fmt(_subjects),
                          icon: Icons.menu_book_outlined,
                          accent: AppColors.primary,
                        ),
                        StatCard(
                          title: 'Chapters',
                          value: _fmt(_chapters),
                          icon: Icons.library_books_outlined,
                          accent: AppColors.success,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 28),
                const SectionLabel('STUDENTS'),
                _menuCard(
                  title: 'Students & Access',
                  subtitle: 'Assign programme, edit profile, block access',
                  icon: Icons.people_outline,
                  color: AppColors.primary,
                  badge: (_unassignedStudents ?? 0) > 0
                      ? StatusBadge(
                          label: '$_unassignedStudents unassigned',
                          color: AppColors.warning,
                        )
                      : null,
                  onTap: () => _open(const StudentManagementScreen()),
                ),
                _menuCard(
                  title: 'Progress & Reports',
                  subtitle: 'Review scores, answers and reset attempts',
                  icon: Icons.insights_outlined,
                  color: AppColors.success,
                  badge: (_attempts ?? 0) > 0
                      ? StatusBadge(
                          label: '$_attempts attempt${_attempts == 1 ? '' : 's'}',
                          color: AppColors.success,
                        )
                      : null,
                  onTap: () => _open(const ProgressReportsScreen()),
                ),
                const SizedBox(height: 16),
                const SectionLabel('TEACHING TOOLS'),
                _menuCard(
                  title: 'Teacher Whiteboard',
                  subtitle: 'Draw multi-page lessons & save PDF/PNG to chapters',
                  icon: Icons.draw_outlined,
                  color: const Color(0xFF1F8A70),
                  badge: const StatusBadge(
                    label: 'New',
                    color: Color(0xFF1F8A70),
                  ),
                  onTap: () => _open(const TeacherWhiteboardScreen()),
                ),
                _menuCard(
                  title: 'SHIKHAR Curriculum Packs',
                  subtitle: 'Sync any bundled Class 6-10 or NDA pack to Supabase',
                  icon: Icons.auto_stories_outlined,
                  color: const Color(0xFF4658C7),
                  badge: const StatusBadge(
                    label: '40,400 Qs',
                    color: Color(0xFF4658C7),
                  ),
                  onTap: () => _open(const CurriculumPackScreen()),
                ),
                const SizedBox(height: 16),
                const SectionLabel('ACADEMICS'),
                _menuCard(
                  title: 'Programme Structure',
                  subtitle: 'Programmes, subjects and chapters',
                  icon: Icons.account_tree_outlined,
                  color: AppColors.violet,
                  onTap: () => _open(const ChapterManagementScreen()),
                ),
                _menuCard(
                  title: 'Lesson Topics',
                  subtitle: 'Topic notes, ordering and publishing',
                  icon: Icons.topic_outlined,
                  color: AppColors.primary,
                  onTap: () => _open(const TopicManagementScreen()),
                ),
                _menuCard(
                  title: 'PDF Resources',
                  subtitle: 'Upload notes, worksheets and books',
                  icon: Icons.picture_as_pdf_outlined,
                  color: AppColors.danger,
                  onTap: () => _open(const ResourceManagementScreen()),
                ),
                const SizedBox(height: 16),
                const SectionLabel('ASSESSMENTS'),
                _menuCard(
                  title: 'Test Corner',
                  subtitle: 'Create, edit and publish MCQ & written tests',
                  icon: Icons.assignment_outlined,
                  color: AppColors.violet,
                  badge: (_draftTests ?? 0) > 0
                      ? StatusBadge(
                          label: '$_draftTests draft${_draftTests == 1 ? '' : 's'}',
                          color: AppColors.warning,
                        )
                      : null,
                  onTap: () => _open(const TestManagementScreen()),
                ),
                const SizedBox(height: 16),
                const SectionLabel('AI & COMMUNICATION'),
                _menuCard(
                  title: 'SHIKHAR AI',
                  subtitle: 'Generate draft topics & tests, ask about app data',
                  icon: Icons.auto_awesome_outlined,
                  color: AppColors.violet,
                  onTap: () => _open(const AiAssistantScreen()),
                ),
                _menuCard(
                  title: 'Announcements',
                  subtitle: 'Share school updates with students',
                  icon: Icons.campaign_outlined,
                  color: AppColors.warning,
                  badge: StatusBadge(
                    label: 'Soon',
                    color: AppColors.textSecondary,
                  ),
                  onTap: () => showAppSnackBar(
                    context,
                    'Announcements module is coming soon.',
                  ),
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

  Widget _menuCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    Widget? badge,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GlassCard(
        onTap: onTap,
        child: Row(
          children: [
            Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.heading(size: 15),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 8),
                        badge,
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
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
