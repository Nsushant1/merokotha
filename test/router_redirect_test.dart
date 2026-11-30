import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/app.dart';
import 'package:hamrokotha/core/router/app_router.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';

/// Guards the auth-redirect contract fixed for the sign-in navigation loop:
///
/// * the [GoRouter] instance stays stable across auth/profile emissions
///   (recreating it dropped the navigation stack and snapped back to `/`);
/// * signed-out users are still sent to login for protected routes.
void main() {
  test('router instance survives auth emissions without recreating', () async {
    final authEvents = StreamController<User?>();
    addTearDown(authEvents.close);
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => authEvents.stream),
        currentUserProvider.overrideWith((ref) => Stream.value(null)),
      ],
    );
    addTearDown(container.dispose);

    final before = container.read(appRouterProvider('/login'));
    authEvents.add(null);
    // Let the stream emission flow through authStateProvider and the
    // refresh notifier (which must NOT rebuild appRouterProvider).
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final after = container.read(appRouterProvider('/login'));

    expect(identical(before, after), isTrue);
  });

  testWidgets('signed-out deep link to a protected route lands on login', (
    tester,
  ) async {
    // Test font metrics are wider than production fonts; shrink text so
    // the login screen's fixed-width rows lay out as on a real device.
    tester.platformDispatcher.textScaleFactorTestValue = 0.8;
    addTearDown(
      tester.platformDispatcher.clearTextScaleFactorTestValue,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          currentUserProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const HamroKothaApp(initialLocation: '/home'),
      ),
    );
    await tester.pumpAndSettle();

    // Login screen renders (Google + email options), not the home feed.
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Find your next home.'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('signed-out users stay on the public login route', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 0.8;
    addTearDown(
      tester.platformDispatcher.clearTextScaleFactorTestValue,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          currentUserProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const HamroKothaApp(initialLocation: '/login'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Continue with Google'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
