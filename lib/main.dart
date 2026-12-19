import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/shikhar_app.dart';
import 'core/config/supabase_config.dart';
import 'core/state/app_settings.dart';
import 'core/state/exam_clock.dart';
import 'core/state/study_progress.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Local state first so the very first frame already uses the saved skin,
  // XP and countdowns.
  await AppSettings.load();
  await StudyProgress.load();
  await ExamStore.load();

  final url = SupabaseConfig.url;
  final publishableKey = SupabaseConfig.publishableKey;

  if (url.isEmpty || publishableKey.isEmpty) {
    runApp(const ShikharApp());
    return;
  }

  await Supabase.initialize(
    url: url,
    publishableKey: publishableKey,
  );

  runApp(const ShikharApp());
}
