
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../students/student_management.dart';
import 'chapter_management.dart';
import 'topic_management.dart';
import '../../dashboard/resource_management.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  static const Color background = Color(0xFF090D0B);
  static const Color surface = Color(0xFF151C18);
  static const Color green = Color(0xFF35E879);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: Colors.white,
        title: const Text(
          'SHIKHAR ADMIN',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              _message(context, 'Announcements module coming next.');
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();

              if (context.mounted) {
                Navigator.of(context).popUntil(
                  (route) => route.isFirst,
                );
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome back, Admin!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Manage your learning platform from one place.',
                style: TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 25),

              _sectionTitle('OVERVIEW'),

              LayoutBuilder(
                builder: (context, constraints) {
                  final columns =
                      constraints.maxWidth > 650 ? 4 : 2;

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
                Icons.public,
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
                'Manage Classes',
                'Organise classes and batches',
                Icons.class_outlined,
              ),
              _menuCard(
                context,
                'Manage Subjects',
                'Subjects and syllabus',
                Icons.book_outlined,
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
                    color: Colors.white38,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        title,
        style: const TextStyle(
          color: green,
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
    return Card(
      color: surface,
      margin: const EdgeInsets.only(bottom: 11),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(
          color: Color(0xFF29372F),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 7,
        ),
        leading: Icon(icon, color: green, size: 28),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Colors.white54),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          color: green,
          size: 16,
        ),
        onTap: () {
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
            _message(
              context,
              '$title module will be connected next.',
            );
          }
        },
      ),
    );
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminDashboard.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF29372F),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(
            icon,
            color: AdminDashboard.green,
            size: 27,
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
