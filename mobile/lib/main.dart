import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/theme.dart';
import 'core/api_client.dart';
import 'integration/connection.dart';
import 'core/night_vision.dart';
import 'shared/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final inter = await rootBundle.loadString('assets/fonts/Inter-OFL.txt');
    yield LicenseEntryWithLineBreaks(['Inter'], inter);
  });
  final night = initialNightVisionProvider.overrideWithValue(
    await readNightVision(),
  );
  if (demoMode) {
    runApp(ProviderScope(overrides: [night], child: const AstroGazeApp()));
    return;
  }
  if (publishableKey.isEmpty) {
    runApp(
      MaterialApp(
        theme: astroTheme(),
        home: const Scaffold(
          body: Center(
            child: Text('Set SUPABASE_PUBLISHABLE_KEY to connect AstroGaze.'),
          ),
        ),
      ),
    );
    return;
  }
  final supabase = await Supabase.initialize(
    url: hostedSupabase,
    publishableKey: publishableKey,
    debug: false,
  );
  runApp(
    ProviderScope(
      overrides: [
        night,
        hostedAuthProvider.overrideWithValue(supabase.client.auth),
        apiBaseProvider.overrideWithValue(hostedApi),
        accessTokenProvider.overrideWithValue(
          SupabaseTokens(supabase.client.auth),
        ),
      ],
      child: const AstroGazeApp(),
    ),
  );
}
