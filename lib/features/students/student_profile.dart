import 'package:flutter/material.dart';

import '../../core/data/buddies.dart';
import '../../core/data/student_repository.dart';
import '../../core/state/app_settings.dart';
import '../../core/state/exam_clock.dart';
import '../../core/state/study_progress.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/study_theme.dart';
import '../../shared/ui.dart';

class StudentProfileView extends StatelessWidget {
  const StudentProfileView({
    super.key,
    required this.profile,
    required this.onRefresh,
    required this.onSignOut,
    required this.onReplayIntro,
    required this.onOpenExams,
  });

  final StudentProfile? profile;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onSignOut;
  final VoidCallback onReplayIntro;
  final VoidCallback onOpenExams;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return AnimatedBuilder(
      animation: Listenable.merge([AppSettings.instance, StudyProgress.instance]),
      builder: (context, _) {
        final settings = AppSettings.instance;
        final progress = StudyProgress.instance;
        final buddy = buddyById(settings.buddyId);

        return SafeArea(
          child: RefreshIndicator(
            color: palette.accent,
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
              children: [
                Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Profile',
                      style: AppFonts.heading(
                        size: 16,
                        color: palette.ink,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _IdentityCard(profile: profile, onSaved: onRefresh),
                const SizedBox(height: 20),
                GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Column(
                    children: [
                      ActionRow(
                        icon: Icons.system_update_alt_rounded,
                        iconColor: palette.body,
                        title: 'Check for Updates',
                        subtitle: 'Version 1.0.0 · up to date',
                        dense: true,
                        onTap: () => _toast(context, 'You are on the latest version.'),
                      ),
                      Divider(height: 1, color: palette.hairline),
                      ActionRow(
                        icon: Icons.event_available_outlined,
                        iconColor: palette.body,
                        title: 'My attendance',
                        subtitle: 'Your attendance report and class timetable',
                        dense: true,
                        onTap: () => _toast(
                          context,
                          'Attendance syncs with your school register soon.',
                        ),
                      ),
                      Divider(height: 1, color: palette.hairline),
                      ActionRow(
                        icon: Icons.edit_calendar_outlined,
                        iconColor: palette.body,
                        title: 'My school exams',
                        subtitle:
                            'Add your exam dates so your teacher can help you prepare',
                        dense: true,
                        onTap: onOpenExams,
                      ),
                      Divider(height: 1, color: palette.hairline),
                      ActionRow(
                        icon: Icons.campaign_outlined,
                        iconColor: palette.body,
                        title: 'Messages from your teacher',
                        subtitle: 'Announcements for your class',
                        dense: true,
                        onTap: () => _toast(context, 'No new announcements right now.'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const SectionLabel('APPEARANCE'),
                Text(
                  'Pick a look, or dark for the eyes at night.',
                  style: AppFonts.body(size: 12, color: palette.body),
                ),
                const SizedBox(height: 12),
                _AppearanceStrip(
                  selected: settings.skinId,
                  onSelect: (id) {
                    settings.setSkin(id);
                  },
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(child: SectionLabel('YOUR AI BUDDY', padding: EdgeInsets.zero)),
                    TagPill(
                      text: buddy.role.toUpperCase(),
                      color: buddy.color,
                      background: buddy.color.withValues(alpha: 0.12),
                      dense: true,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  onTap: onReplayIntro,
                  child: Row(
                    children: [
                      Container(
                        height: 40,
                        width: 40,
                        decoration: BoxDecoration(
                          color: buddy.color.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(buddy.icon, color: buddy.color, size: 19),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${buddy.name} · ${buddy.role}',
                              style: AppFonts.heading(
                                size: 14,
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
                      Text(
                        'Change',
                        style: AppFonts.body(size: 11.5, color: palette.accent),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const SectionLabel('ENTRANCE EXAMS'),
                Text(
                  settings.examOpen.isEmpty
                      ? 'None opened for you yet.'
                      : '${settings.examOpen.length} opened for you.',
                  style: AppFonts.body(size: 12, color: palette.body),
                ),
                if (settings.examRequests.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Waiting for your teacher: ${settings.examRequests.join(', ')}',
                    style: AppFonts.body(
                      size: 12,
                      color: palette.amber,
                      weight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final exam in const [
                      'JEE',
                      'NEET',
                      'CUET',
                      'NDA',
                      'Olympiad',
                    ])
                      OutlinedButton(
                        onPressed: settings.examRequests.contains(exam) ||
                                settings.examOpen.contains(exam)
                            ? null
                            : () {
                                settings.requestExam(exam);
                                _toast(context, 'Requested $exam from your teacher.');
                              },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          backgroundColor: settings.examRequests.contains(exam)
                              ? palette.amberSoft
                              : Colors.white,
                        ),
                        child: Text(
                          settings.examRequests.contains(exam)
                              ? 'Waiting · $exam'
                              : 'Ask for $exam',
                          style: AppFonts.body(
                            size: 11.5,
                            color: palette.ink,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      IconTile(
                        icon: Icons.workspace_premium_outlined,
                        color: palette.accent,
                        size: 38,
                        iconSize: 19,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'My class: ${profile?.className ?? 'Not assigned'}',
                              style: AppFonts.heading(
                                size: 14,
                                color: palette.ink,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Locked: only your teacher can change it',
                              style: AppFonts.body(size: 11.5, color: palette.muted),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.lock_outline_rounded,
                          size: 16, color: palette.muted),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const SectionLabel('PRIVACY'),
                GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  child: Column(
                    children: [
                      SettingRow(
                        title: 'Show me on the leaderboard',
                        subtitle: 'Others see your first name and last initial',
                        icon: Icons.leaderboard_outlined,
                        iconColor: palette.amber,
                        value: settings.leaderboard,
                        onChanged: settings.setLeaderboard,
                      ),
                      Divider(height: 1, color: palette.hairline),
                      SettingRow(
                        title: 'Club sounds',
                        subtitle: settings.clubSounds
                            ? 'Chimes when a club is joined'
                            : 'Silent. The voice button still works',
                        icon: Icons.volume_up_outlined,
                        iconColor: palette.danger,
                        value: settings.clubSounds,
                        onChanged: settings.setClubSounds,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const SectionLabel('REMINDERS'),
                GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  child: Column(
                    children: [
                      SettingRow(
                        title: 'School exam reminders',
                        subtitle:
                            'The evening before and the morning of each exam',
                        icon: Icons.event_note_outlined,
                        iconColor: palette.amber,
                        value: settings.examReminders,
                        onChanged: settings.setExamReminders,
                      ),
                      Divider(height: 1, color: palette.hairline),
                      SettingRow(
                        title: 'Daily study reminder',
                        subtitle: 'At 6 pm, unless you already studied that day',
                        icon: Icons.alarm_outlined,
                        iconColor: palette.danger,
                        value: settings.studyReminder,
                        onChanged: settings.setStudyReminder,
                      ),
                      Divider(height: 1, color: palette.hairline),
                      SettingRow(
                        title: 'League results',
                        subtitle: "Monday morning, when last week's results are in",
                        icon: Icons.bar_chart_rounded,
                        iconColor: palette.amber,
                        value: settings.leagueResults,
                        onChanged: settings.setLeagueResults,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.surface.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your teacher at Ramas Academy can see your progress: '
                        'chapters opened, streak, XP and how you did on each '
                        'question.',
                        style: AppFonts.body(size: 11, color: palette.muted),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${progress.chaptersOpened} chapters opened · '
                        '${progress.topicsRead} lessons read · '
                        '${progress.testsTaken} tests submitted on this device.',
                        style: AppFonts.body(size: 11, color: palette.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () => _resetProgress(context),
                  child: Row(
                    children: [
                      IconTile(
                        icon: Icons.restart_alt_rounded,
                        color: palette.danger,
                        size: 36,
                        iconSize: 18,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Reset Progress',
                              style: AppFonts.heading(
                                size: 14,
                                color: palette.ink,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Clears XP, streak and opened chapters on this device',
                              style: AppFonts.body(size: 11.5, color: palette.muted),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          size: 19, color: palette.muted),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Center(
                  child: TextButton(
                    onPressed: onSignOut,
                    child: Text(
                      'SIGN OUT',
                      style: AppFonts.label(
                        size: 11,
                        color: palette.danger,
                        spacing: 1.4,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    'SHIKHAR · powered by Ramas Academy',
                    style: AppFonts.label(
                      size: 9,
                      color: palette.muted,
                      spacing: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _resetProgress(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset progress?'),
        content: const Text(
          'This clears the XP, streak and opened chapters saved on this device. '
          'Test results sent to your teacher are not deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await StudyProgress.instance.reset();
      if (context.mounted) {
        _toast(context, 'Progress reset on this device.');
      }
    }
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.profile, required this.onSaved});

  final StudentProfile? profile;
  final Future<void> Function() onSaved;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final progress = StudyProgress.instance;

    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              AvatarOrb(
                label: profile?.initials ?? 'S',
                size: 56,
                trailingBadge: Container(
                  height: 20,
                  width: 20,
                  decoration: BoxDecoration(
                    color: palette.accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.edit, size: 10, color: Colors.white),
                ),
                onTap: () => _editName(context),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (profile?.name.isEmpty ?? true)
                          ? 'Add your name'
                          : profile!.name,
                      style: AppFonts.heading(
                        size: 17,
                        color: palette.ink,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      profile?.email ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.body(size: 11.5, color: palette.body),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              TagPill(
                text: 'LEVEL ${progress.level}',
                color: palette.accent,
                background: palette.accentSoft,
                dense: true,
              ),
              const SizedBox(width: 6),
              TagPill(
                text: '${progress.xp} XP',
                color: palette.blue,
                background: palette.blueSoft,
                dense: true,
              ),
              const SizedBox(width: 6),
              TagPill(
                text: '${progress.activeStreak} DAY STREAK',
                color: palette.amber,
                background: palette.amberSoft,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.terrain_rounded, size: 15, color: palette.muted),
              const SizedBox(width: 6),
              Text(
                AppSettings.instance.goal,
                style: AppFonts.body(size: 12, color: palette.body),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _editName(context),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Edit',
                  style: AppFonts.body(size: 12, color: palette.accent),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editName(BuildContext context) async {
    final controller = TextEditingController(text: profile?.name ?? '');

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Aditya Pandit'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (name == null || name.isEmpty) return;

    try {
      await StudentRepository.saveName(name);
      await onSaved();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Name updated.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save name: $error')),
        );
      }
    }
  }
}

class _AppearanceStrip extends StatelessWidget {
  const _AppearanceStrip({required this.selected, required this.onSelect});

  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: StudySkin.all.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final skin = StudySkin.all[index];
          final active = skin.id == selected;

          return GestureDetector(
            onTap: () => onSelect(skin.id),
            child: SizedBox(
              width: 78,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: skin.thumbnail,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: active ? palette.accent : palette.hairline,
                        width: active ? 2 : 1,
                      ),
                    ),
                    child: active
                        ? Align(
                            alignment: Alignment.topRight,
                            child: Padding(
                              padding: const EdgeInsets.all(5),
                              child: Icon(
                                Icons.check_circle_rounded,
                                size: 15,
                                color: palette.accent,
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    skin.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.body(
                      size: 11,
                      color: active ? palette.ink : palette.body,
                      weight: active ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Add and remove the student's own school exams.
class SchoolExamsScreen extends StatefulWidget {
  const SchoolExamsScreen({super.key});

  @override
  State<SchoolExamsScreen> createState() => _SchoolExamsScreenState();
}

class _SchoolExamsScreenState extends State<SchoolExamsScreen> {
  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return AnimatedBuilder(
      animation: ExamStore.instance,
      builder: (context, _) {
        final exams = ExamStore.instance.events;

        return StudentPage(
          title: 'My school exams',
          actions: [
            IconButton(
              onPressed: _addExam,
              icon: Icon(Icons.add_rounded, color: palette.accent),
            ),
          ],
          child: ListView(
            children: [
              Text(
                'Exam dates',
                style: AppFonts.display(size: 26, color: palette.ink),
              ),
              const SizedBox(height: 6),
              Text(
                'Add every test and paper. The countdown on your home screen '
                'follows the nearest one.',
                style: AppFonts.body(size: 13, color: palette.body),
              ),
              const SizedBox(height: 20),
              if (exams.isEmpty)
                const EmptyState(
                  icon: Icons.edit_calendar_outlined,
                  title: 'No exams added',
                  subtitle: 'Add a paper to start a countdown.',
                )
              else
                for (final exam in exams)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      padding: const EdgeInsets.all(15),
                      child: Row(
                        children: [
                          IconTile(
                            icon: Icons.event_outlined,
                            color: palette.amber,
                            size: 38,
                            iconSize: 18,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  exam.title,
                                  style: AppFonts.heading(
                                    size: 14,
                                    color: palette.ink,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  exam.whenLabel,
                                  style: AppFonts.body(
                                    size: 11.5,
                                    color: palette.body,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => ExamStore.instance.remove(exam.id),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 19,
                              color: palette.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _addExam,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add an exam'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _addExam() async {
    final titleController = TextEditingController();
    var pickedDate = DateTime.now().add(const Duration(days: 30));

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            0,
            22,
            24 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add an exam', style: AppFonts.display(size: 23)),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Exam name',
                  hintText: 'Unit test 2 · Science',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: sheetContext,
                    initialDate: pickedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) {
                    setSheetState(() => pickedDate = picked);
                  }
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text(
                  '${pickedDate.day}/${pickedDate.month}/${pickedDate.year}',
                ),
              ),
              const SizedBox(height: 18),
              GradientButton(
                label: 'Save exam',
                onPressed: () {
                  final title = titleController.text.trim();
                  if (title.isEmpty) return;
                  ExamStore.instance.add(
                    ExamEvent(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      title: title,
                      date: DateTime(
                        pickedDate.year,
                        pickedDate.month,
                        pickedDate.day,
                        9,
                      ),
                    ),
                  );
                  Navigator.pop(sheetContext, true);
                },
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exam added to your countdowns.')),
      );
    }
  }
}
