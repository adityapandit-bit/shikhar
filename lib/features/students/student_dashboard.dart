import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/data/student_repository.dart';
import '../../core/state/app_settings.dart';
import '../../core/theme/study_theme.dart';
import '../../shared/ui.dart';
import '../home/welcome_screen.dart';
import '../onboarding/onboarding_flow.dart';
import 'student_home.dart';
import 'student_library.dart';
import 'student_profile.dart';
import 'student_tests.dart';

/// The student app shell: Path (home), Learn (library), Tests and Profile.
class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  late int _tab = widget.initialTab;

  bool _loading = true;
  String? _error;
  StudentProfile? _profile;
  List<SubjectSummary> _subjects = const [];
  bool _onboardingScheduled = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final profile = await StudentRepository.loadProfile();

      if (profile == null) {
        throw Exception('Profile not found. Contact your administrator.');
      }

      var subjects = const <SubjectSummary>[];
      try {
        subjects = await StudentRepository.loadSubjects(profile.classId);
      } catch (_) {
        subjects = const <SubjectSummary>[];
      }

      if (!mounted) return;

      setState(() {
        _profile = profile;
        _subjects = subjects;
        _loading = false;
      });

      _maybeOnboard(profile);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  void _maybeOnboard(StudentProfile profile) {
    if (_onboardingScheduled) return;
    if (AppSettings.instance.onboarded) return;

    _onboardingScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      final done = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => OnboardingFlow(profile: profile),
        ),
      );

      if (!mounted) return;
      if (done == true) {
        await _load();
      }
    });
  }

  void _openSubject(SubjectSummary subject) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SubjectChaptersScreen(
          subject: subject,
          className: _profile?.className ?? 'My class',
        ),
      ),
    );
  }

  void _openExams() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SchoolExamsScreen()),
    );
  }

  Future<void> _replayIntro() async {
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => OnboardingFlow(profile: _profile),
      ),
    );

    if (done == true && mounted) {
      await _load();
    }
  }

  Future<void> _signOut() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {
      // Even if the network call fails, take the student back to the gate.
    }

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return Scaffold(
      backgroundColor: palette.paper,
      body: AppBackground(child: _body()),
      bottomNavigationBar: AppBottomBar(
        index: _tab,
        onChanged: (index) => setState(() => _tab = index),
        items: const [
          NavItem('PATH', Icons.route_outlined, Icons.route_rounded),
          NavItem('LEARN', Icons.menu_book_outlined, Icons.menu_book_rounded),
          NavItem('TESTS', Icons.fact_check_outlined, Icons.fact_check_rounded),
          NavItem('ME', Icons.person_outline_rounded, Icons.person_rounded),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const SafeArea(
        child: LoadingState(label: 'Opening your space'),
      );
    }

    if (_error != null) {
      return SafeArea(
        child: ErrorState(
          message: 'Could not load your profile.\n$_error',
          onRetry: _load,
        ),
      );
    }

    return IndexedStack(
      index: _tab,
      children: [
        StudentHomeView(
          profile: _profile,
          subjects: _subjects,
          onOpenSubject: _openSubject,
          onOpenProfile: () => setState(() => _tab = 3),
          onOpenExams: _openExams,
          onOpenLibrary: () => setState(() => _tab = 1),
          onRefresh: _load,
        ),
        StudentLibraryView(
          profile: _profile,
          subjects: _subjects,
          onRefresh: _load,
          onOpenSubject: _openSubject,
        ),
        const StudentTestsHome(),
        StudentProfileView(
          profile: _profile,
          onRefresh: _load,
          onSignOut: _signOut,
          onReplayIntro: _replayIntro,
          onOpenExams: _openExams,
        ),
      ],
    );
  }
}
