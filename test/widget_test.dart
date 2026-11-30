import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/app.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';

/// Smoke test for the app shell.
///
/// Replaces the `flutter create` counter test that previously lived here: it
/// asserted against a counter widget this project never had, so it had been
/// failing since the app was scaffolded.
void main() {
  testWidgets('the app boots and installs its router', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        // Firebase is not initialised in tests; the shell only needs auth to
        // resolve to "signed out" to pick the redirect.
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          currentUserProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const HamroKothaApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(MaterialApp), findsOneWidget);
    // The first screen is already the destination: the landing header
    // renders directly with no splash route and no loading screen in the
    // navigation stack (one loading experience = the OS launch screen).
    expect(find.text('Find your next home.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // Tear the tree down so no provider timers/subscriptions linger.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
