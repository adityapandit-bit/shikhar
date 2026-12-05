
import 'package:flutter/material.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SHIKHAR ADMIN'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome, Admin!',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text('Manage your tuition from one place.'),
            const SizedBox(height: 24),

            const Text(
              'Academic Programs',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),

            _dashboardCard(
              context,
              'Classes 7, 8 & 9',
              'School Tuition',
              Icons.school,
            ),
            _dashboardCard(
              context,
              'Classes 10, 11 & 12',
              'Board Preparation',
              Icons.menu_book,
            ),
            _dashboardCard(
              context,
              'NDA Preparation',
              'Competitive Exams',
              Icons.military_tech,
            ),
            _dashboardCard(
              context,
              'SAT Preparation',
              'International Exams',
              Icons.public,
            ),

            const SizedBox(height: 24),
            const Text(
              'Management',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),

            _dashboardCard(
              context,
              'Manage Students',
              'Student records',
              Icons.people,
            ),
            _dashboardCard(
              context,
              'Manage Subjects',
              'Subjects and syllabus',
              Icons.book,
            ),
            _dashboardCard(
              context,
              'Manage Content',
              'Notes, PDFs, videos and tests',
              Icons.folder,
            ),
            _dashboardCard(
              context,
              'Announcements',
              'Updates for students',
              Icons.notifications,
            ),
          ],
        ),
      ),
    );
  }

  Widget _dashboardCard(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, size: 30),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$title section coming soon!')),
          );
        },
      ),
    );
  }
}
