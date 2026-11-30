import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/core/startup/startup_gate.dart';

/// Regression test for the startup Directionality crash: [StartupGate]
/// renders its splash/error views before [HamroKothaApp] (and its
/// MaterialApp) exists, so the gate must supply its own MaterialApp
/// ancestor. Without it, the Scaffold throws "No Directionality widget
/// found" on the very first frame.
///
/// Firebase is not initialised in tests, so init fails and the gate
/// lands on its retryable error view — which exercises the same
/// MaterialApp ancestry as the splash view.
void main() {
  testWidgets('startup gate paints without a Directionality crash', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: StartupGate()),
    );
    // Let Firebase init fail and the gate settle on its error view.
    await tester.pumpAndSettle();

    expect(find.text("Couldn't start HamroKotha"), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
