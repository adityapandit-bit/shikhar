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

  Future<int?> _count(String table) async {
    try {
      final data = await supabase.from(table).select('id');
      return (data as List).length;
    } catch (_) {
      return null;
    }
  }

  Future<int?> _studentCount() async {
    try {
      final data = await supabase
          .from('profiles')
          .select('id')
          .eq('role', 'student');
      return (data as List).length;
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadStats() async {
    setState(() => loadingStats = true);

    final results = await Future.wait([
      _studentCount(),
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

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _comingSoon(String title) {
    _message('$title module will be connected next.');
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
                    _topIcon(
                      Icons.refresh_rounded,
                      onTap: _loadStats,
                    ),
                    const SizedBox(width: 8),
                    _topIcon(
                      Icons.logout_rounded,
                      onTap: _logout,
                    ),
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
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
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
                const SectionLabel('MAIN ACTIONS'),
                _primaryActions(),
                const SizedBox(height: 28),
                const SectionLabel('STUDENT OPERATIONS'),
                _menuCard(
                  title: 'Students & Access',
                  subtitle: 'Assign programme, edit profile and block access',
                  icon: Icons.people_outline,
                  color: AppColors.cyan,
                  onTap: () => _open(const StudentManagementScreen()),
                ),
                _menuCard(
                  title: 'Progress & Reports',
                  subtitle: 'Scores, attempts and progress reset requests',
                  icon: Icons.insights_outlined,
                  color: AppColors.success,
                  onTap: () => _comingSoon('Progress & Reports'),
                ),
                const SizedBox(height: 16),
                const SectionLabel('ACADEMICS'),
                _menuCard(
                  title: 'Programme Structure',
                  subtitle: 'Classes, subjects and chapters',
                  icon: Icons.account_tree_outlined,
                  color: AppColors.violet,
                  onTap: () => _open(const ChapterManagementScreen()),
                ),
                _menuCard(
                  title: 'Lesson Topics',
                  subtitle: 'Add topic notes and explanations',
                  icon: Icons.topic_outlined,
                  color: AppColors.cyan,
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
                  subtitle: 'Create MCQ and written tests',
                  icon: Icons.assignment_outlined,
                  color: AppColors.violet,
                  onTap: () => _comingSoon('Test Corner'),
                ),
                _menuCard(
                  title: 'Question Bank',
                  subtitle: 'Manage generated and teacher-added questions',
                  icon: Icons.quiz_outlined,
                  color: AppColors.cyan,
                  onTap: () => _comingSoon('Question Bank'),
                ),
                const SizedBox(height: 16),
                const SectionLabel('AI & COMMUNICATION'),
                _menuCard(
                  title: 'SHIKHAR AI',
                  subtitle:
                      'Generate content, read app data and ask Save karun?',
                  icon: Icons.auto_awesome_outlined,
                  color: AppColors.violet,
                  onTap: () => _comingSoon('SHIKHAR AI'),
                ),
                _menuCard(
                  title: 'Announcements',
                  subtitle: 'Share important updates with students',
                  icon: Icons.campaign_outlined,
                  color: AppColors.warning,
                  onTap: () => _comingSoon('Announcements'),
                ),
                const SizedBox(height: 28),
                const Center(
                  child: Text(
                    'SHIKHAR • Learn • Grow • Achieve',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                
