import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/app.dart';
import 'package:hamrokotha/core/i18n/localization.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/chat/providers/chat_providers.dart';
import 'package:hamrokotha/features/customer/providers/customers_providers.dart';
import 'package:hamrokotha/features/customer/providers/room_view_mode_provider.dart';
import 'package:hamrokotha/features/notification/notification_providers.dart';
import 'package:hamrokotha/features/owner/providers/owner_providers.dart';
import 'package:hamrokotha/features/settings/presentation/screens/settings_screen.dart';
import 'package:hamrokotha/shared/models/user_model.dart';

/// Minimal Firebase [User] stand-in: only null-ness matters to the router
/// guard, and [uid] to session helpers.
class _FakeUser implements User {
  @override
  String get uid => 'test-uid';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopCoordinator extends NotificationCoordinator {
  @override
  void build() {}
}

UserModel _testUser() => UserModel(
  id: 'test-uid',
  name: 'Test User',
  phone: '9800000000',
  role: UserRole.customer,
  createdAt: DateTime(2024, 1, 1),
  updatedAt: DateTime(2024, 1, 1),
);

ProviderContainer _signedInContainer() => ProviderContainer(
  overrides: [
    authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
    currentUserProvider.overrideWith((ref) => Stream.value(_testUser())),
    favouriteIdsProvider.overrideWith((ref) => Stream.value(const <String>[])),
    ownerListingsProvider.overrideWith((ref) => const Stream.empty()),
    totalUnreadProvider.overrideWith((ref) => Stream.value(0)),
    notificationCoordinatorProvider.overrideWith(() => _NoopCoordinator()),
  ],
);

ProviderScope _signedInScope({required Widget child}) => ProviderScope(
  overrides: [
    authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
    currentUserProvider.overrideWith((ref) => Stream.value(_testUser())),
    favouriteIdsProvider.overrideWith((ref) => Stream.value(const <String>[])),
    ownerListingsProvider.overrideWith((ref) => const Stream.empty()),
    totalUnreadProvider.overrideWith((ref) => Stream.value(0)),
    notificationCoordinatorProvider.overrideWith(() => _NoopCoordinator()),
  ],
  child: child,
);

/// Guards the functional Settings section:
///
/// * every row renders and performs its real action (no placeholders);
/// * the /settings route is registered and protected by the auth guard.
void main() {
  testWidgets('settings screen renders every functional row', (tester) async {
    await tester.pumpWidget(
      _signedInScope(child: const MaterialApp(home: SettingsScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('ACCOUNT & SECURITY'), findsOneWidget);
    expect(find.text('Account information'), findsOneWidget);
    expect(find.text('Sign out'), findsWidgets);
    expect(find.text('NOTIFICATIONS'), findsOneWidget);
    expect(find.text('Push notifications'), findsOneWidget);
    expect(find.text('APP PREFERENCES'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Room view'), findsOneWidget);
    expect(find.text('PRIVACY & SUPPORT'), findsOneWidget);
    expect(find.text('About Hamro Kotha'), findsOneWidget);
  });

  testWidgets('room view setting flips the shared listing default', (
    tester,
  ) async {
    final container = _signedInContainer();
    addTearDown(container.dispose);
    expect(container.read(roomViewModeProvider), isFalse);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Grid'));
    await tester.tap(find.text('Grid'));
    await tester.pumpAndSettle();
    expect(container.read(roomViewModeProvider), isTrue);

    await tester.ensureVisible(find.text('List'));
    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    expect(container.read(roomViewModeProvider), isFalse);
  });

  testWidgets('language setting switches the app locale', (tester) async {
    final container = _signedInContainer();
    addTearDown(container.dispose);
    expect(container.read(localeProvider), 'en');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('ने'));
    await tester.tap(find.text('ने'));
    await tester.pumpAndSettle();
    expect(container.read(localeProvider), 'ne');

    await tester.ensureVisible(find.text('EN'));
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(container.read(localeProvider), 'en');
  });

  testWidgets('push switch toggles without backend calls', (tester) async {
    final container = _signedInContainer();
    addTearDown(container.dispose);
    expect(container.read(pushNotificationsProvider), isTrue);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(container.read(pushNotificationsProvider), isFalse);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(container.read(pushNotificationsProvider), isTrue);
  });

  testWidgets('sign-out row asks for confirmation first', (tester) async {
    await tester.pumpWidget(
      _signedInScope(child: const MaterialApp(home: SettingsScreen())),
    );
    await tester.pumpAndSettle();

    // Two "Sign out" matches: the row and (later) the dialog button.
    await tester.tap(find.text('Sign out').first);
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to sign out?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to sign out?'), findsNothing);
  });

  testWidgets('signed-in users can open settings through the router', (
    tester,
  ) async {
    await tester.pumpWidget(
      _signedInScope(child: const HamroKothaApp(initialLocation: '/settings')),
    );
    await tester.pumpAndSettle();

    expect(find.text('ACCOUNT & SECURITY'), findsOneWidget);
  });

  testWidgets('signed-out users are bounced from settings to login', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 0.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          currentUserProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const HamroKothaApp(initialLocation: '/settings'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('ACCOUNT & SECURITY'), findsNothing);
  });
}
