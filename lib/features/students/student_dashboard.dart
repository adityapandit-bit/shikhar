import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../home/welcome_screen.dart';

class StudentDashboard extends StatelessWidget {
  const StudentDashboard({super.key});

  static const background = Color(0xFF090D0B);
  static const surface = Color(0xFF151C18);
  static const green = Color(0xFF35E879);

  Future<void> _logout(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();

    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final name = user?.userMetadata?['full_name']?.toString().trim();
    final email = user?.email ?? 'Student';

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: Colors.white,
        title: const Text(
          'SHIKHAR',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            name == null || name.isEmpty
                ? 'Welcome, Student'
                : 'Welcome, $name',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            email,
            style: const TextStyle(color: Colors.white60),
          ),
          const SizedBox(height: 28),
          _dashboardCard(
            context,
            icon: Icons.school_outlined,
            title: 'My Subjects',
            subtitle: 'Browse your subjects and chapters',
          ),
          _dashboardCard(
            context,
            icon: Icons.menu_book_outlined,
            title: 'Learning Resources',
            subtitle: 'Open notes, topics and PDFs',
          ),
          _dashboardCard(
            context,
            icon: Icons.assignment_outlined,
            title: 'Tests & Assignments',
            subtitle: 'Practice tests will be available soon',
          ),
          _dashboardCard(
            context,
            icon: Icons.insights_outlined,
            title: 'My Progress',
            subtitle: 'Track your learning progress',
          ),
        ],
      ),
    );
  }

  Widget _dashboardCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF29372F)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: Icon(icon, color: green, size: 30),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            subtitle,
            style: const TextStyle(color: Colors.white60),
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          color: green,
          size: 16,
        ),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$title module coming next.')),
          );
        },
      ),
    );
  }
}
