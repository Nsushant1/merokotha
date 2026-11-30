import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrokotha/core/startup/startup_gate.dart';

/// Entry point is intentionally thin: paint the startup gate immediately
/// and let it own Firebase init, session/profile resolution, first-paint
/// warm-up and failure recovery.
///
/// Blocking `runApp` on initialization used to freeze the app on the OS
/// launch logo whenever init stalled, with no recourse. The gate always
/// paints (branded splash, then either the destination or a retryable
/// error), so startup can never be an infinite loader again.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const ProviderScope(child: StartupGate()));
}
