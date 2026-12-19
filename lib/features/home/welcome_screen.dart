import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/study_theme.dart';
import '../../shared/ui.dart';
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
    final palette = StudyTheme.of(context);

    return Scaffold(
      backgroundColor: palette.paper,
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
            children: [
              const Row(
                children: [
                  Wordmark(),
                  Spacer(),
                  TagPill(
                    text: 'RAMAS ACADEMY',
                    color: AppColors.amber,
                    background: Color(0xFFFCF0DE),
                    dense: true,
                  ),
                ],
              ),
              const SizedBox(height: 46),
              Text(
                'Your school.\nYour climb.',
                style: AppFonts.display(size: 40, color: palette.ink, height: 1.05),
              ),
              const SizedBox(height: 14),
              Text(
                'Chapters, papers, streaks and a study buddy that knows your '
                'syllabus — everything your class needs, in one quiet place.',
                style: AppFonts.body(size: 14, color: palette.body, height: 1.55),
              ),
              const SizedBox(height: 26),
              GradientButton(
                label: 'Get started',
                icon: Icons.arrow_forward_rounded,
                onPressed: () => _openLogin(context),
              ),
              const SizedBox(height: 26),
              InkPanel(
                child: Column(
                  children: [
                    _bullet(
                      palette,
                      Icons.route_rounded,
                      'A path, not a pile',
                      'Subjects, chapters and lessons in the order your teacher '
                          'planned them.',
                    ),
                    const SizedBox(height: 16),
                    _bullet(
                      palette,
                      Icons.local_fire_department_rounded,
                      'Streaks and XP clubs',
                      'A little every day: XP, levels and daily clubs that make '
                          'revision stick.',
                    ),
                    const SizedBox(height: 16),
                    _bullet(
                      palette,
                      Icons.fact_check_outlined,
                      'Test corner',
                      'MCQ and written papers with scores your teacher can see.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const SectionLabel('BUILT FOR'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  TagPill(text: 'CLASSES 6–12', color: AppColors.textSecondary),
                  TagPill(text: 'CBSE', color: AppColors.textSecondary),
                  TagPill(text: 'STATE BOARDS', color: AppColors.textSecondary),
                  TagPill(text: 'JEE · NEET', color: AppColors.textSecondary),
                ],
              ),
              const SizedBox(height: 30),
              Center(
                child: Text(
                  'SHIKHAR · powered by Ramas Academy',
                  style: AppFonts.label(
                    size: 9.5,
                    color: palette.muted,
                    spacing: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bullet(Palette palette, IconData icon, String title, String body) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 34,
          width: 34,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 17, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppFonts.heading(size: 13.5, color: palette.onInk),
              ),
              const SizedBox(height: 3),
              Text(
                body,
                style: AppFonts.body(size: 11.5, color: palette.onInkMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
