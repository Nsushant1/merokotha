import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/app.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/customer/providers/room_view_mode_provider.dart';
import 'package:hamrokotha/features/landing/presentation/widgets/landing_toggle_view.dart';

/// Guards Task 1: list is the default room presentation everywhere, and the
/// manual grid/list toggle still works where offered.
///
/// Home and Search already share [roomViewModeProvider] (default list);
/// Landing and the detail "More rooms" section now use it too, so one
/// toggle flips every feed through the same state.
void main() {
  test('room view defaults to list', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(roomViewModeProvider), isFalse);
  });

  testWidgets('landing toggle flips the shared view mode', (tester) async {
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(null)),
        currentUserProvider.overrideWith((ref) => Stream.value(null)),
      ],
    );
    expect(container.read(roomViewModeProvider), isFalse);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HamroKothaApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Landing renders (listings backends stay in their loading/error
    // states without Firebase); the toggle is always visible.
    expect(find.byType(LandingToggleView), findsOneWidget);

    await tester.tap(find.byType(LandingToggleView));
    await tester.pumpAndSettle();
    expect(container.read(roomViewModeProvider), isTrue);

    await tester.tap(find.byType(LandingToggleView));
    await tester.pumpAndSettle();
    expect(container.read(roomViewModeProvider), isFalse);

    // Tear down so no provider retry timers linger (Firestore backends
    // retry without a backend in tests).
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });
}
