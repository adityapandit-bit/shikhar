import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/data/buddies.dart';
import '../../core/data/student_repository.dart';
import '../../core/state/app_settings.dart';
import '../../core/state/exam_clock.dart';
import '../../core/state/study_progress.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/study_theme.dart';
import '../../shared/ui.dart';
import '../ai/ai_assistant_screen.dart';

class StudentHomeView extends StatelessWidget {
  const StudentHomeView({
    super.key,
    required this.profile,
    required this.subjects,
    required this.onOpenSubject,
    required this.onOpenProfile,
    required this.onOpenExams,
    required this.onOpenLibrary,
    required this.onRefresh,
  });

  final StudentProfile? profile;
  final List<SubjectSummary> subjects;
  final ValueChanged<SubjectSummary> onOpenSubject;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenExams;
  final VoidCallback onOpenLibrary;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return AnimatedBuilder(
      animation: Listenable.merge([
        StudyProgress.instance,
        AppSettings.instance,
        ExamStore.instance,
      ]),
      builder: (context, _) {
        final progress = StudyProgress.instance;
        final settings = AppSettings.instance;
        final buddy = buddyById(settings.buddyId);
        final firstName = profile?.firstName ?? 'Student';

        return RefreshIndicator(
          color: palette.accent,
          backgroundColor: palette.surface,
          onRefresh: onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
            children: [
              Row(
                children: [
                  const Wordmark(),
                  const Spacer(),
                  StatPill(
                    icon: Icons.local_fire_department_rounded,
                    value: '${progress.activeStreak}',
                  ),
                  const SizedBox(width: 6),
                  StatPill(
                    icon: Icons.diamond_rounded,
                    value: '${progress.xp}',
                    color: palette.blue,
                  ),
                  const SizedBox(width: 10),
                  AvatarOrb(
                    label: profile?.initials ?? 'S',
                    size: 36,
                    onTap: onOpenProfile,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'Welcome back, $firstName',
                style: AppFonts.display(size: 29, color: palette.ink),
              ),
              const SizedBox(height: 6),
              Text(
                'Pick up where you would like to study today.',
                style: AppFonts.body(size: 13.5, color: palette.body),
              ),
              const SizedBox(height: 20),
              _LevelCard(progress: progress),
              const SizedBox(height: 14),
              _ClubPanel(progress: progress),
              const SizedBox(height: 18),
              _StreakCard(
                progress: progress,
                subjects: subjects,
              ),
              const SizedBox(height: 20),
              _CountdownPanel(onTap: onOpenExams),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: SectionLabel('YOUR CLASS', padding: EdgeInsets.zero)),
                  TagPill(
                    text: (profile?.className ?? 'Not assigned').toUpperCase(),
                    color: palette.amber,
                    background: palette.amberSoft,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const SectionLabel('ENTRANCE EXAMS'),
              _ExamStrip(),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(child: SectionLabel('SUBJECT', padding: EdgeInsets.zero)),
                  GestureDetector(
                    onTap: onOpenLibrary,
                    child: Text(
                      'See all',
                      style: AppFonts.body(size: 11.5, color: palette.accent),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (subjects.isEmpty)
                const EmptyState(
                  icon: Icons.menu_book_outlined,
                  title: 'No subjects yet',
                  subtitle:
                      'Your teacher has not published subjects for your class.',
                )
              else
                GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Column(
                    children: [
                      for (var i = 0; i < subjects.length; i++) ...[
                        ActionRow(
                          iconWidget: _SubjectMark(name: subjects[i].name),
                          title: subjects[i].name,
                          subtitle: _subjectSubtitle(subjects[i], progress),
                          progress: subjects[i].chapterCount == 0
                              ? null
                              : (progress.chaptersOpenedIn(subjects[i].name) /
                                      subjects[i].chapterCount)
                                  .clamp(0.0, 1.0)
                                  .toDouble(),
                          onTap: () => onOpenSubject(subjects[i]),
                        ),
                        if (i != subjects.length - 1)
                          Divider(height: 1, color: palette.hairline),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 18),
              GlassCard(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AiAssistantScreen(),
                    ),
                  );
                },
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: buddy.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(buddy.icon, color: buddy.color, size: 21),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${buddy.name} · ${buddy.role}',
                            style: AppFonts.heading(
                              size: 14.5,
                              color: palette.ink,
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            buddy.tagline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.body(size: 11.5, color: palette.body),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: palette.muted, size: 20),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Text(
                  'SHIKHAR · learn a little every day',
                  style: AppFonts.label(
                    size: 9.5,
                    color: palette.muted,
                    spacing: 1.3,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _subjectSubtitle(SubjectSummary subject, StudyProgress progress) {
    if (subject.chapterCount == 0) {
      return subject.description.isNotEmpty
          ? subject.description
          : 'Chapters coming soon';
    }

    final opened = progress.chaptersOpenedIn(subject.name);
    if (opened == 0) {
      return '${subject.chapterCount} chapters to explore';
    }

    return 'Chapter $opened of ${subject.chapterCount} in progress';
  }
}

class _SubjectMark extends StatelessWidget {
  const _SubjectMark({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final lower = name.toLowerCase();

    late IconData icon;
    late Color color;

    if (lower.contains('math')) {
      icon = Icons.functions_rounded;
      color = palette.green;
    } else if (lower.contains('science') ||
        lower.contains('physics') ||
        lower.contains('chem') ||
        lower.contains('bio')) {
      icon = Icons.science_outlined;
      color = const Color(0xFF3F8F8A);
    } else if (lower.contains('social') ||
        lower.contains('history') ||
        lower.contains('geo') ||
        lower.contains('civic')) {
      icon = Icons.public_rounded;
      color = palette.amber;
    } else if (lower.contains('english') || lower.contains('hindi')) {
      icon = Icons.translate_rounded;
      color = palette.blue;
    } else if (lower.contains('computer') || lower.contains('it')) {
      icon = Icons.memory_rounded;
      color = const Color(0xFF6C55A8);
    } else {
      icon = Icons.menu_book_outlined;
      color = palette.accent;
    }

    return Container(
      height: 42,
      width: 42,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.progress});

  final StudyProgress progress;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'LEVEL ${progress.level}',
                      style: AppFonts.label(
                        size: 11,
                        color: palette.ink,
                        spacing: 1.5,
                        weight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${progress.xpInLevel} / ${StudyProgress.xpPerLevel} XP',
                      style: AppFonts.label(
                        size: 10.5,
                        color: palette.body,
                        spacing: 1.1,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TrackBar(value: progress.levelProgress, height: 8),
                const SizedBox(height: 8),
                Text(
                  '${progress.xpToNextLevel} XP to level ${progress.level + 1}',
                  style: AppFonts.body(size: 11, color: palette.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          InkWell(
            onTap: () => _showShop(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                color: palette.blueSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Icon(Icons.storefront_rounded, size: 17, color: palette.blue),
                  const SizedBox(height: 4),
                  Text(
                    'SHOP',
                    style: AppFonts.label(
                      size: 9,
                      color: palette.blue,
                      spacing: 1,
                      weight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showShop(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'XP Shop',
              style: AppFonts.display(size: 24, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'Spend XP on streak freezes, extra practice papers and themes. '
              'The shop opens with the next update.',
              style: AppFonts.body(size: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            Text(
              'You have ${progress.xp} XP',
              style: AppFonts.heading(size: 14),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.pop(sheetContext),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClubPanel extends StatelessWidget {
  const _ClubPanel({required this.progress});

  final StudyProgress progress;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final next = progress.nextClubMilestone;

    return InkPanel(
      onTap: () => _showClubSheet(context),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                ),
                child: const Icon(
                  Icons.shield_rounded,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily XP Clubs',
                      style: AppFonts.heading(
                        size: 15,
                        color: palette.onInk,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Earn $next XP today to join the ${progress.clubName}',
                      style: AppFonts.body(size: 11.5, color: palette.onInkMuted),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: palette.onInkMuted,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _MilestoneRail(progress: progress),
        ],
      ),
    );
  }

  void _showClubSheet(BuildContext context) {
    const ladder = [
      ('Spark', 100),
      ('Flame', 200),
      ('Emerald', 300),
      ('Gold', 400),
      ('Diamond', 500),
    ];

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Daily XP Clubs', style: AppFonts.display(size: 23)),
            const SizedBox(height: 8),
            Text(
              'XP earned today moves you up the ladder. Clubs reset every '
              'midnight, so there is always a fresh start.',
              style: AppFonts.body(size: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            for (final step in ladder)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      progress.todayXp >= step.$2
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      size: 16,
                      color: progress.todayXp >= step.$2
                          ? AppColors.success
                          : AppColors.textMuted,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${step.$1} Club',
                      style: AppFonts.body(size: 13, color: AppColors.textPrimary),
                    ),
                    const Spacer(),
                    Text(
                      '${step.$2} XP',
                      style: AppFonts.label(size: 10, spacing: 0.6),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(sheetContext),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MilestoneRail extends StatelessWidget {
  const _MilestoneRail({required this.progress});

  final StudyProgress progress;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final milestones = StudyProgress.clubMilestones;

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final slot = width / milestones.length;
            final span = slot * (milestones.length - 1);

            return SizedBox(
              height: 22,
              child: Stack(
                children: [
                  Positioned(
                    left: slot / 2,
                    width: span,
                    top: 10,
                    child: Container(
                      height: 2,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  Positioned(
                    left: slot / 2,
                    width: span * progress.clubProgress,
                    top: 10,
                    child: Container(
                      height: 2,
                      decoration: BoxDecoration(
                        color: palette.green,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  for (var i = 0; i < milestones.length; i++)
                    Positioned(
                      left: slot * (i + 0.5) - 4,
                      top: 7,
                      child: Container(
                        height: 8,
                        width: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: progress.todayXp >= milestones[i]
                              ? palette.green
                              : palette.inkPanel,
                          border: Border.all(
                            color: progress.todayXp >= milestones[i]
                                ? palette.green
                                : Colors.white.withValues(alpha: 0.35),
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        Row(
          children: [
            for (final milestone in milestones)
              Expanded(
                child: Center(
                  child: Text(
                    '$milestone',
                    style: AppFonts.label(
                      size: 9,
                      color: palette.onInkMuted,
                      spacing: 0.4,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            Text(
              '${progress.todayXp} XP today',
              style: AppFonts.label(
                size: 9.5,
                color: palette.onInk,
                spacing: 0.6,
                weight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.progress, required this.subjects});

  final StudyProgress progress;
  final List<SubjectSummary> subjects;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final safe = progress.streakSafe;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              size: 18,
              color: safe ? palette.amber : palette.muted,
            ),
            const SizedBox(width: 7),
            Text(
              safe ? "Today's streak is safe" : 'Light the flame today',
              style: AppFonts.heading(
                size: 13.5,
                color: palette.ink,
                weight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (progress.activeStreak > 0)
              TagPill(
                text: '${progress.activeStreak} DAY STREAK',
                color: palette.amber,
                background: palette.amberSoft,
                dense: true,
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final subject in subjects.take(4))
              _StreakChip(
                label: subject.name,
                done: progress.studiedSubjectToday(subject.name),
                onTap: () {
                  StudyProgress.instance.markSubjectStudied(subject.name);
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          '${subject.name} marked for today. Streak kept alive.',
                        ),
                      ),
                    );
                },
              ),
            if (subjects.isEmpty)
              _StreakChip(
                label: 'Study',
                done: progress.studiedToday,
                onTap: () {},
              ),
          ],
        ),
      ],
    );
  }
}

class _StreakChip extends StatelessWidget {
  const _StreakChip({
    required this.label,
    required this.done,
    required this.onTap,
  });

  final String label;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: done ? palette.greenSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: done ? palette.green.withValues(alpha: 0.25) : palette.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (done) ...[
              Icon(Icons.check_circle_rounded, size: 13, color: palette.green),
              const SizedBox(width: 5),
            ],
            Text(
              label.toUpperCase(),
              style: AppFonts.label(
                size: 9.5,
                spacing: 1,
                color: done ? palette.green : palette.body,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountdownPanel extends StatefulWidget {
  const _CountdownPanel({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_CountdownPanel> createState() => _CountdownPanelState();
}

class _CountdownPanelState extends State<_CountdownPanel> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final event = ExamStore.instance.nextEvent;

    if (event == null) {
      return InkPanel(
        onTap: widget.onTap,
        child: Text(
          'No exams added yet. Add your school exams to see a countdown.',
          style: AppFonts.body(size: 12.5, color: palette.onInkMuted),
        ),
      );
    }

    final remaining = event.remaining(_now);
    final overdue = remaining.isNegative;
    final safeRemaining = overdue ? Duration.zero : remaining;
    final days = safeRemaining.inDays;
    final hours = safeRemaining.inHours % 24;
    final minutes = safeRemaining.inMinutes % 60;
    final seconds = safeRemaining.inSeconds % 60;

    final soon = !overdue && safeRemaining.inDays < 7;

    final ist = _now.toUtc().add(const Duration(hours: 5, minutes: 30));
    final clock = '${ist.hour.toString().padLeft(2, '0')}:'
        '${ist.minute.toString().padLeft(2, '0')}:'
        '${ist.second.toString().padLeft(2, '0')}';

    return InkPanel(
      onTap: widget.onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.hourglass_bottom_rounded, size: 15, color: palette.amber),
              const SizedBox(width: 7),
              Text(
                'COUNTDOWNS',
                style: AppFonts.label(
                  size: 10,
                  color: palette.amber,
                  spacing: 1.8,
                  weight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                'IST $clock',
                style: AppFonts.label(
                  size: 9.5,
                  color: palette.onInkMuted,
                  spacing: 0.8,
                  weight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _CountUnit(label: 'DAYS', value: days),
              _CountUnit(label: 'HRS', value: hours),
              _CountUnit(label: 'MIN', value: minutes),
              _CountUnit(label: 'SEC', value: seconds),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: Colors.white.withValues(alpha: 0.10), height: 1),
          const SizedBox(height: 12),
          Text(
            'EVENT',
            style: AppFonts.label(
              size: 9,
              color: palette.onInkMuted,
              spacing: 1.6,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            event.title,
            style: AppFonts.heading(
              size: 16.5,
              color: palette.onInk,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Container(
                height: 6,
                width: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: overdue
                      ? palette.onInkMuted
                      : soon
                          ? palette.amber
                          : palette.green,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                overdue
                    ? 'COMPLETED'
                    : soon
                        ? 'GETTING CLOSE'
                        : 'ON TIME',
                style: AppFonts.label(
                  size: 9.5,
                  spacing: 1.2,
                  weight: FontWeight.w800,
                  color: overdue
                      ? palette.onInkMuted
                      : soon
                          ? palette.amber
                          : palette.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            event.whenLabel,
            style: AppFonts.body(size: 11.5, color: palette.onInkMuted),
          ),
        ],
      ),
    );
  }
}

class _CountUnit extends StatelessWidget {
  const _CountUnit({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return Padding(
      padding: const EdgeInsets.only(left: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            label,
            style: AppFonts.label(
              size: 8.5,
              color: palette.onInkMuted,
              spacing: 1.2,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value.toString().padLeft(2, '0'),
            style: AppFonts.digits(size: 22, color: palette.onInk),
          ),
        ],
      ),
    );
  }
}

class _ExamStrip extends StatelessWidget {
  static const List<(String, IconData)> _exams = [
    ('JEE', Icons.engineering_outlined),
    ('NEET', Icons.medical_services_outlined),
    ('SAT', Icons.public_rounded),
    ('CUET', Icons.school_outlined),
    ('NDA', Icons.shield_outlined),
    ('Olympiad', Icons.emoji_events_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final exam in _exams)
          _ExamChip(
            label: exam.$1,
            icon: exam.$2,
            state: settings.examOpen.contains(exam.$1)
                ? _ExamState.open
                : settings.examRequests.contains(exam.$1)
                    ? _ExamState.waiting
                    : _ExamState.locked,
            onTap: () => _ask(context, exam.$1),
          ),
      ],
    );
  }

  void _ask(BuildContext context, String name) {
    final settings = AppSettings.instance;
    if (settings.examOpen.contains(name)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name is open. Practice papers are in Tests.')),
      );
      return;
    }

    if (settings.examRequests.contains(name)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name request already sent to your teacher.')),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 2, 22, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ask for $name', style: AppFonts.display(size: 23)),
            const SizedBox(height: 8),
            Text(
              'Entrance exam tracks open when your teacher adds them for your '
              'class. Send a request and it will show up here as waiting.',
              style: AppFonts.body(size: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: 'Send request',
              icon: Icons.send_rounded,
              onPressed: () {
                settings.requestExam(name);
                Navigator.pop(sheetContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Request sent for $name.')),
                );
              },
            ),
            const SizedBox(height: 10),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Not now'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ExamState { locked, waiting, open }

class _ExamChip extends StatelessWidget {
  const _ExamChip({
    required this.label,
    required this.icon,
    required this.state,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final _ExamState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final tint = state == _ExamState.locked ? palette.muted : palette.amber;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: palette.surface.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: state == _ExamState.waiting
                ? palette.amber.withValues(alpha: 0.35)
                : palette.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              state == _ExamState.open
                  ? icon
                  : state == _ExamState.waiting
                      ? Icons.hourglass_top_rounded
                      : Icons.lock_outline_rounded,
              size: 13,
              color: tint,
            ),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppFonts.heading(
                    size: 11.5,
                    color: palette.ink,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  state == _ExamState.open
                      ? 'OPEN'
                      : state == _ExamState.waiting
                          ? 'WAITING'
                          : 'LOCKED',
                  style: AppFonts.label(
                    size: 7.5,
                    spacing: 0.8,
                    weight: FontWeight.w700,
                    color: tint,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
