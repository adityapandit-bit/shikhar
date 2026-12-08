import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/shikhar_app.dart';
import 'core/config/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeController.instance.init();
  SystemChrome.setSystemUIOverlayStyle(
    AppTheme.overlayStyleFor(ThemeController.instance.effectiveBrightness),
  );

  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      );
    } catch (_) {
      runApp(
        const ShikharApp(
          startupError:
              'Could not initialize backend connection. Please restart the app.',
        ),
      );
      return;
    }
  }

  runApp(const ShikharApp());
}
