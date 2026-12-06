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

  Future<void> _loadStats() async {
    final results = await Future.wait([
      _count('students'),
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

  void _handleTap(String title) {
    if (title == 'Manage Students') {
      _open(const StudentManagementScreen());
    } else if (title == 'Manage Chapters') {
      _open(const ChapterManagementScreen());
    } else if (title == 'Manage Topics') {
      _open(const TopicManagementScreen());
    } else if (title == 'Manage Content') {
      _open(const ResourceManagementScreen());
    } else {
      _message('$title module will be connected next.');
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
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
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'SHIKHAR ADMIN',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      _circleIcon(
                        Icons.refresh_rounded,
                        onTap: _loadStats,
                      ),
                      const SizedBox(width: 10),
                      _circleIcon(
                        Icons.notifications_none_rounded,
                        onTap: () =>
                            _message('Announcements module coming next.'),
                      ),
                      const SizedBox(width: 10),
                      _circleIcon(
                        Icons.logout_rounded,
                        onTap: _logout,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Welcome back, Admin!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Manage your learning platform from one place.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 26),
                  _sectionTitle('OVERVIEW'),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth > 650 ? 4 : 2;

                      return GridView.count(
                        crossAxisCount: columns,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.35,
                        children: [
                          _StatCard(
                            title: 'Students',
                            value: _fmt(students),
                            icon: Icons.people_alt_outlined,
                          ),
                          _StatCard(
                            title: 'Classes',
                            value: _fmt(classes),
                            icon: Icons.school_outlined,
                          ),
                          _StatCard(
                            title: 'Subjects',
                            value: _fmt(subjects),
                            icon: Icons.menu_book_outlined,
                          ),
                          _StatCard(
                            title: 'Chapters',
                            value: _fmt(chapters),
                            icon: Icons.library_books_outlined,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  _sectionTitle('ACADEMIC PROGRAMS'),
                  _menuCard(
                    'Classes 7, 8 & 9',
                    'School tuition',
                    Icons.school_outlined,
                  ),
                  _menuCard(
                    'Classes 10, 11 & 12',
                    'Board preparation',
                    Icons.menu_book_outlined,
                  ),
                  _menuCard(
                    'NDA Preparation',
                    'Defence entrance preparation',
                    Icons.shield_outlined,
                  ),
                  _menuCard(
                    'SAT Preparation',
                    'International exam preparation',
                    Icons.public_rounded,
                  ),
                  const SizedBox(height: 28),
                  _sectionTitle('MANAGEMENT'),
                  _menuCard(
                    'Manage Students',
                    'Add and manage student records',
                    Icons.people_outline,
                  ),
                  _menuCard(
                    'Manage Chapters',
                    'Create and publish chapters',
                    Icons.library_books_outlined,
                  ),
                  _menuCard(
                    'Manage Topics',
                    'Add lessons and topic content',
                    Icons.topic_outlined,
                  ),
                  _menuCard(
                    'Manage Content',
                    'Notes, PDFs and learning material',
                    Icons.folder_open_outlined,
                  ),
                  _menuCard(
                    'Tests & Assignments',
                    'Create and manage assessments',
                    Icons.assignment_outlined,
                  ),
                  _menuCard(
                    'Announcements',
                    'Share important updates',
                    Icons.campaign_outlined,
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
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _circleIcon(IconData icon, {required VoidCallback onTap}) {
    return GlassCard(
      padding: const EdgeInsets.all(10),
      onTap: onTap,
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.cyan,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.4,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _menuCard(String title, String subtitle, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GlassCard(
        onTap: () => _handleTap(title),
        child: Row(
          children: [
            Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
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
              color: AppColors.cyan,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
