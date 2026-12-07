import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/auth/auth_gate.dart';
import '../../../core/theme/app_theme.dart';
import '../../students/student_management.dart';
import 'chapter_management.dart';
import 'resource_management.dart';
import 'topic_management.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final supabase = Supabase.instance.client;

  bool loadingStats = true;
  int? students;
  int? classes;
  int? subjects;
  int? chapters;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<int?> _count(String table, {bool onlyStudents = false}) async {
    try {
      final List data = onlyStudents
          ? await supabase.from(table).select('id').eq('role', 'student')
          : await supabase.from(table).select('id');
      return data.length;
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadStats() async {
    setState(() => loadingStats = true);

    final results = await Future.wait([
      _count('profiles', onlyStudents: true),
      _count('learning_classes'),
      _count('learning_subjects'),
      _count('learning_chapters'),
    ]);

    if (!mounted) return;

    setState(() {
      students = results[0];
      classes = results[1];
      subjects = results[2];
      chapters = results[3];
      loadingStats = false;
    });
  }

  String _fmt(int? value) {
    if (loadingStats || value == null) return '–';
    return value.toString();
  }

  Future<void> _logout() async {
    await supabase.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthGate()),
      (route) => false,
    );
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
    if (mounted) _loadStats();
  }

  void _comingSoon(String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title module will be connected next.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.cyan,
            onRefresh: _loadStats,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              children: [
                Row(
                  children: [
                    Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        gradient: AppGradients.primary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_outlined,
                        color: Colors.white,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SHIKHAR ADMIN',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Manage learning, students and tests',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _topIcon(Icons.refresh_rounded, _loadStats),
                    const SizedBox(width: 8),
                    _topIcon(Icons.logout_rounded, _logout),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Dashboard',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Everything organised in one place.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 22),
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
                          value: _fmt(students),
                          icon: Icons.people_alt_outlined,
                        ),
                        StatCard(
                          title: 'Programmes',
                          value: _fmt(classes),
                          icon: Icons.school_outlined,
                          accent: AppColors.violet,
                        ),
                        StatCard(
                          title: 'Subjects',
                          value: _fmt(subjects),
                          icon: Icons.menu_book_outlined,
                        ),
                        StatCard(
                          title: 'Chapters',
                          value: _fmt(chapters),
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
                  'Students & Access',
                  'Assign programme, edit profile, block access',
                  Icons.people_outline,
                  AppColors.cyan,
                  () => _open(const StudentManagementScreen()),
                ),
                _menuCard(
                  'Progress & Reports',
                  'Scores, attempts and reset requests',
                  Icons.insights_outlined,
                  AppColors.success,
                  () => _comingSoon('Progress & Reports'),
                ),
                const SizedBox(height: 16),
                const SectionLabel('ACADEMICS'),
                _menuCard(
                  'Programme Structure',
                  'Classes, subjects and chapters',
                  Icons.account_tree_outlined,
                  AppColors.violet,
                  () => _open(const ChapterManagementScreen()),
                ),
                _menuCard(
                  'Lesson Topics',
                  'Topic notes and explanations',
                  Icons.topic_outlined,
                  AppColors.cyan,
                  () => _open(const TopicManagementScreen()),
                ),
                _menuCard(
                  'PDF Resources',
                  'Notes, worksheets and books',
                  Icons.picture_as_pdf_outlined,
                  AppColors.danger,
                  () => _open(const ResourceManagementScreen()),
                ),
                const SizedBox(height: 16),
                const SectionLabel('ASSESSMENTS'),
                _menuCard(
                  'Test Corner',
                  'MCQ and written tests',
                  Icons.assignment_outlined,
                  AppColors.violet,
                  () => _comingSoon('Test Corner'),
                ),
                const SizedBox(height: 16),
                const SectionLabel('AI & COMMUNICATION'),
                _menuCard(
                  'SHIKHAR AI',
                  'Generate content, read data, ask before saving',
                  Icons.auto_awesome_outlined,
                  AppColors.violet,
                  () => _comingSoon('SHIKHAR AI'),
                ),
                _menuCard(
                  'Announcements',
                  'Share updates with students',
                  Icons.campaign_outlined,
                  AppColors.warning,
                  () => _comingSoon('Announcements'),
                ),
                const SizedBox(height: 28),
                const Center(
                  child: Text(
                    'SHIKHAR • Learn • Grow • Achieve',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topIcon(IconData icon, VoidCallback onTap) {
    return GlassCard(
      padding: const EdgeInsets.all(10),
      onTap: onTap,
      child: Icon(icon, color: AppColors.textSecondary, size: 20),
    );
  }

  Widget _menuCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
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
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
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
