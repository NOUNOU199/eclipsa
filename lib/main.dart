import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/staging/staging_app.dart';
import 'features/staging/staging_configuration.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final manrope = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Manrope'], manrope);
  });
  final staging = StagingConfiguration.fromEnvironment();
  runApp(
    staging == null
        ? const ProviderScope(child: AstroGazeApp())
        : StagingApp(configuration: staging),
  );
}
