import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../auth/login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _openLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              Row(
                children: [
                  Container(
                    height: 48,
                    width: 48,
                    decoration: BoxDecoration(
                      gradient: AppGradients.primary,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.violet.withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.trending_up_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SHIKHAR',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.8,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'LEARN • GROW • ACHIEVE',
                          style: TextStyle(
                            color: AppColors.violet,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 44),
              const Text(
                'Your School.\nYour Growth.\nYour Future.',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 38,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'A clean learning platform for classes, subjects, chapters, notes, tests and progress tracking.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 15.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              GradientButton(
                label: 'GET STARTED',
                icon: Icons.arrow_forward_rounded,
                onPressed: () => _openLogin(context),
              ),
              const SizedBox(height: 32),
              const SectionLabel('PROGRAMMES'),
              _programmeGrid(),
              const SizedBox(height: 28),
              const SectionLabel('WHAT STUDENTS GET'),
              _featureCard(
                icon: Icons.menu_book_outlined,
                title: 'Organised Study',
                subtitle:
                    'Students see only their assigned programme, subjects, chapters, topics and PDFs.',
              ),
              _featureCard(
                icon: Icons.assignment_outlined,
                title: 'Test Corner',
                subtitle:
                    'MCQ and written tests with scores, attempts and review flow.',
              ),
              _featureCard(
                icon: Icons.insights_outlined,
                title: 'Personal Progress',
                subtitle:
                    'A clean profile and progress dashboard for every student.',
              ),
              const SizedBox(height: 28),
              const Center(
                child: Text(
                  'SHIKHAR © 2026',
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
    );
  }

  Widget _programmeGrid() {
    final items = [
      ('Class 10', Icons.school_outlined),
      ('Class 11', Icons.science_outlined),
      ('Class 12', Icons.workspace_premium_outlined),
      ('NDA', Icons.shield_outlined),
      ('SAT', Icons.public_rounded),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 520 ? 3 : 2;

        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.65,
          children: items.map((item) {
            return GlassCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 36,
                    width: 36,
                    decoration: BoxDecoration(
                      color: AppColors.cyan.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      item.$2,
                      color: AppColors.cyan,
                      size: 19,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    item.$1,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _featureCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, color: Colors.white, size: 23),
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
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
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
          ],
        ),
      ),
    );
  }
}
