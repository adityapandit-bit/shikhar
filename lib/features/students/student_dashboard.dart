import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../home/welcome_screen.dart';
import 'student_library.dart';
import 'student_tests.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  final supabase = Supabase.instance.client;

  bool loading = true;
  String? error;
  String name = '';
  String email = '';
  String programme = 'Not assigned';
  bool active = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final user = supabase.auth.currentUser;
      if (user == null) {
        throw Exception('No active session.');
      }

      final data = await supabase
          .from('profiles')
          .select('email, full_name, is_active, learning_classes(name)')
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        throw Exception('Profile not found. Contact admin.');
      }

      final classData = data['learning_classes'];

      if (!mounted) return;

      setState(() {
        name = (data['full_name'] ?? '').toString().trim();
        email = (data['email'] ?? user.email ?? '').toString();
        active = data['is_active'] == true;
        programme = classData is Map && classData['name'] != null
            ? classData['name'].toString()
            : 'Not assigned';
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  Future<void> _logout() async {
    await supabase.auth.signOut();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  void _openStudy() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StudentClassesScreen()),
    );
  }

  void _openTests() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StudentTestsHome()),
    );
  }

  void _comingSoon(String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title will be available soon.')),
    );
  }

  void _notAssigned() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Your programme is not assigned yet. Contact admin.'),
      ),
    );
  }

  bool get canOpen => active && programme != 'Not assigned';

  @override
  Widget build(BuildContext context) {
    final displayName = name.isEmpty ? 'Student' : name;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Could not load profile.\n$error',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadProfile,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(22),
                        children: [
                          _topBar(),
                          const SizedBox(height: 28),
                          Text(
                            'Hi, $displayName',
                            style: AppFonts.heading(
                              size: 30,
                              weight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Choose what you want to do today.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 24),
                          _profileCard(),
                          const SizedBox(height: 26),
                          const SectionLabel('START LEARNING'),
                          _mainActions(),
                          const SizedBox(height: 26),
                          const SectionLabel('PERSONAL DASHBOARD'),
                          _progressGrid(),
                          const SizedBox(height: 20),
                          _secondaryCard(
                            title: 'Reset progress request',
                            subtitle:
                                'Ask admin to reset your test attempts or progress.',
                            icon: Icons.restart_alt_rounded,
                            color: AppColors.warning,
                            onTap: () => _comingSoon('Reset request'),
                          ),
                          _secondaryCard(
                            title: 'Account help',
                            subtitle:
                                'Contact admin if your programme or details are wrong.',
                            icon: Icons.support_agent_rounded,
                            color: AppColors.violet,
                            onTap: () => _comingSoon('Account help'),
                          ),
                          const SizedBox(height: 24),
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

  Widget _topBar() {
    return Row(
      children: [
        Container(
          height: 44,
          width: 44,
          decoration: BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.trending_up_rounded,
            color: Colors.white,
            size: 23,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'SHIKHAR',
            style: AppFonts.heading(size: 18),
          ),
        ),
        GlassCard(
          padding: const EdgeInsets.all(10),
          onTap: _logout,
          child: const Icon(
            Icons.logout_rounded,
            color: AppColors.textSecondary,
            size: 20,
          ),
        ),
      ],
    );
  }

  Widget _profileCard() {
    final statusColor = active ? AppColors.success : AppColors.danger;
    final initials = (name.isNotEmpty ? name : email).isNotEmpty
        ? (name.isNotEmpty ? name : email)[0].toUpperCase()
        : '?';

    return GlassCard(
      glow: true,
      child: Row(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Student Profile' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.heading(size: 17),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(programme, AppColors.violet),
                    _chip(active ? 'Active' : 'Blocked', statusColor),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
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
            subtitle: 'Subjects, chapters, topics and PDFs',
            icon: Icons.menu_book_outlined,
            onTap: canOpen ? _openStudy : _notAssigned,
          ),
          _bigAction(
            title: 'Test Corner',
            subtitle: 'MCQ and written tests',
            icon: Icons.assignment_outlined,
            onTap: canOpen ? _openTests : _notAssigned,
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
      child: SizedBox(
        height: 130,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const Spacer(),
            Text(title, style: AppFonts.heading(size: 20)),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _progressGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 520 ? 3 : 2;

        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.25,
          children: const [
            StatCard(
              title: 'Tests Done',
              value: '0',
              icon: Icons.check_circle_outline,
              accent: AppColors.success,
            ),
            StatCard(
              title: 'Best Score',
              value: '–',
              icon: Icons.emoji_events_outlined,
              accent: AppColors.warning,
            ),
            StatCard(
              title: 'Progress',
              value: '0%',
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
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.35,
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
