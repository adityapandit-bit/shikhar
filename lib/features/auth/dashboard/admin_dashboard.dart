import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../students/student_management.dart';
import 'chapter_management.dart';
import 'resource_management.dart';
import 'topic_management.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: SingleChildScrollView(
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
                      Icons.notifications_none_rounded,
                      onTap: () => _message(
                        context,
                        'Announcements module coming next.',
                      ),
                    ),
                    const SizedBox(width: 10),
                    _circleIcon(
                      Icons.logout_rounded,
                      onTap: () async {
                        await Supabase.instance.client.auth.signOut();
                        if (context.mounted) {
                          Navigator.of(context)
                              .popUntil((route) => route.isFirst);
                        }
                      },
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
                      children: const [
                        _StatCard(
                          title: 'Students',
                          value: '0',
                          icon: Icons.people_alt_outlined,
                        ),
                        _StatCard(
                          title: 'Classes',
                          value: '6',
                          icon: Icons.school_outlined,
                        ),
                        _StatCard(
                          title: 'Subjects',
                          value: '0',
                          icon: Icons.menu_book_outlined,
                        ),
                        _StatCard(
                          title: 'Courses',
                          value: '2',
                          icon: Icons.workspace_premium_outlined,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 28),
                _sectionTitle('ACADEMIC PROGRAMS'),
                _menuCard(
                  context,
                  'Classes 7, 8 & 9',
                  'School tuition',
                  Icons.school_outlined,
                ),
                _menuCard(
                  context,
                  'Classes 10, 11 & 12',
                  'Board preparation',
                  Icons.menu_book_outlined,
                ),
                _menuCard(
                  context,
                  'NDA Preparation',
                  'Defence entrance preparation',
                  Icons.shield_outlined,
                ),
                _menuCard(
                  context,
                  'SAT Preparation',
                  'International exam preparation',
                  Icons.public_rounded,
                ),
                const SizedBox(height: 28),
                _sectionTitle('MANAGEMENT'),
                _menuCard(
                  context,
                  'Manage Students',
                  'Add and manage student records',
                  Icons.people_outline,
                ),
                _menuCard(
                  context,
                  'Manage Chapters',
                  'Create and publish chapters',
                  Icons.library_books_outlined,
                ),
                _menuCard(
                  context,
                  'Manage Topics',
                  'Add lessons and topic content',
                  Icons.topic_outlined,
                ),
                _menuCard(
                  context,
                  'Manage Content',
                  'Notes, PDFs and learning material',
                  Icons.folder_open_outlined,
                ),
                _menuCard(
                  context,
                  'Tests & Assignments',
                  'Create and manage assessments',
                  Icons.assignment_outlined,
                ),
                _menuCard(
                  context,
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

  Widget _menuCard(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GlassCard(
        onTap: () => _handleTap(context, title),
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

  void _handleTap(BuildContext context, String title) {
    if (title == 'Manage Students') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const StudentManagementScreen(),
        ),
      );
    } else if (title == 'Manage Chapters') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ChapterManagementScreen(),
        ),
      );
    } else if (title == 'Manage Topics') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const TopicManagementScreen(),
        ),
      );
    } else if (title == 'Manage Content') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ResourceManagementScreen(),
        ),
      );
    } else {
      _message(context, '$title module will be connected next.');
    }
  }

  void _message(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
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
