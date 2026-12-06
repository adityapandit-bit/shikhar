import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../auth/login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void openLogin(BuildContext context) {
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _topBar(context),
                const SizedBox(height: 28),
                _FadeIn(child: _hero(context)),
                _sectionTitle('About SHIKHAR'),
                _FadeIn(
                  delay: 100,
                  child: const GlassCard(
                    child: Text(
                      'SHIKHAR is a learning platform designed to make '
                      'education organised, engaging and accessible. It '
                      'brings learning resources, academic guidance and '
                      'progress tracking together in one place.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 15,
                        height: 1.7,
                      ),
                    ),
                  ),
                ),
                _sectionTitle('Our Academic Programs'),
                _infoCard(
                  Icons.school_rounded,
                  'Classes 7, 8 & 9',
                  'Build strong academic foundations.',
                ),
                _infoCard(
                  Icons.menu_book_rounded,
                  'Classes 10, 11 & 12',
                  'Focused board examination preparation.',
                ),
                _infoCard(
                  Icons.shield_outlined,
                  'NDA Preparation',
                  'Prepare for your defence entrance goals.',
                ),
                _infoCard(
                  Icons.public_rounded,
                  'SAT Preparation',
                  'Prepare for international opportunities.',
                ),
                _sectionTitle('Everything You Need to Grow'),
                _pair(
                  _miniCard(
                    Icons.library_books_rounded,
                    'Learning Resources',
                    'Organised notes, chapters and study material.',
                  ),
                  _miniCard(
                    Icons.assignment_rounded,
                    'Tests & Assignments',
                    'Practise concepts and track your progress.',
                  ),
                ),
                const SizedBox(height: 12),
                _pair(
                  _miniCard(
                    Icons.emoji_events_rounded,
                    'Achievements',
                    'Earn XP, build streaks and unlock badges.',
                  ),
                  _miniCard(
                    Icons.insights_rounded,
                    'Progress Tracking',
                    'Understand your learning journey.',
                  ),
                ),
                _sectionTitle('One Platform. Three Experiences.'),
                _infoCard(
                  Icons.person_rounded,
                  'For Students',
                  'Learn, practise and achieve your goals.',
                ),
                _infoCard(
                  Icons.family_restroom_rounded,
                  'For Parents',
                  'Stay informed about academic progress.',
                ),
                _infoCard(
                  Icons.cast_for_education_rounded,
                  'For Teachers',
                  'Organise classes and learning resources.',
                ),
                const SizedBox(height: 28),
                _footer(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Row(
      children: [
        _gradientIcon(Icons.trending_up_rounded, size: 40, iconSize: 24),
        const SizedBox(width: 12),
        const Text(
          'SHIKHAR',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: 3,
          ),
        ),
        const Spacer(),
        OutlinedButton(
          onPressed: () => openLogin(context),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.cyan,
            side: BorderSide(
              color: AppColors.cyan.withValues(alpha: 0.6),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 10,
            ),
          ),
          child: const Text(
            'LOGIN',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
    );
  }

  Widget _hero(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.violet.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: AppColors.violet.withValues(alpha: 0.5),
            ),
          ),
          child: const Text(
            'LEARN  •  GROW  •  ACHIEVE',
            style: TextStyle(
              color: AppColors.cyan,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.8,
            ),
          ),
        ),
        const SizedBox(height: 22),
        ShaderMask(
          shaderCallback: (bounds) =>
              AppGradients.primary.createShader(bounds),
          child: const Text(
            'Reach Your\nHighest Potential.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 40,
              height: 1.12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'A smarter learning experience built to help students learn '
          'better, grow stronger and achieve their goals.',
          
