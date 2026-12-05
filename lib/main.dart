import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/shikhar_app.dart';
import 'core/config/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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
