import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/app_widgets.dart';
import '../auth/login_screen.dart';

class WelcomeScreen extends StatefulWidget {
  final String? notice;

  const WelcomeScreen({super.key, this.notice});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  @override
  void initState() {
    super.initState();
    final notice = widget.notice;
    if (notice != null && notice.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showAppSnackBar(context, notice, isError: true);
      });
    }
  }

  void _openLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
                children: [
                  Row(
                    children: [
                      const AppBrandMark(size: 46, radius: 14, glow: true),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SHIKHAR',
                              style: AppFonts.heading(
                                size: 17,
                                weight: FontWeight.w800,
                                letterSpacing: 1.8,
                              ),
                            ),
                            const SizedBox(height: 1),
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
                      const ThemeModeSwitcher(compact: true),
                      const SizedBox(width: 6),
                      OutlinedButton(
                        onPressed: () => _openLogin(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: const Text('Sign in'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StatusBadge(
                      label: 'COMPLETE SCHOOL LEARNING',
                      color: AppColors.violet,
                      icon: Icons.auto_awesome,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Your School.\nYour Growth.\nYour Future.',
                    style: AppFonts.heading(
                      size: 36,
                      weight: FontWeight.w800,
                      height: 1.12,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'A focused learning platform for programmes, subjects, chapters, topic notes, PDFs, practice tests, and personal progress tracking.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 15,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 28),
                  GradientButton(
                    label: 'GET STARTED',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => _openLogin(context),
                  ),
                  const SizedBox(height: 36),
                  const SectionLabel('PROGRAMMES'),
                  _programmeGrid(),
                  const SizedBox(height: 30),
                  const SectionLabel('WHAT STUDENTS GET'),
                  _featureCard(
                    icon: Icons.menu_book_outlined,
                    title: 'Organised Study',
                    subtitle:
                        'Access only your assigned programme, subjects, published chapters, lesson notes, and PDF resources.',
                  ),
                  _featureCard(
                    icon: Icons.assignment_outlined,
                    title: 'Test Corner',
                    subtitle:
                        'Practice MCQ and written tests with instant scoring, model answers, and full attempt review.',
                  ),
                  _featureCard(
                    icon: Icons.insights_outlined,
                    title: 'Personal Progress',
                    subtitle:
                        'Track completed tests, best scores, and overall programme progress in one dashboard.',
                  ),
                  const SizedBox(height: 28),
                  const AppFooter(text: 'SHIKHAR © 2026'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _programmeGrid() {
    final items = [
      ('Class 6', Icons.auto_stories_outlined, AppColors.success),
      ('Class 7', Icons.menu_book_outlined, AppColors.violet),
      ('Class 8', Icons.school_outlined, AppColors.warning),
      ('Class 9', Icons.import_contacts_outlined, AppColors.primary),
      ('Class 10', Icons.account_balance_outlined, AppColors.primary),
      ('NDA', Icons.shield_outlined, AppColors.success),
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
          childAspectRatio: 1.6,
          children: items.map((item) {
            final color = item.$3;
            return GlassCard(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    height: 36,
                    width: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(item.$2, color: color, size: 19),
                  ),
                  Text(
                    item.$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.heading(size: 14.5),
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
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, color: AppColors.onPrimary, size: 23),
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
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.4,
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
