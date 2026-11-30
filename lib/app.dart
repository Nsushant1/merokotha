import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/i18n/localization.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/notification/notification_providers.dart';

class HamroKothaApp extends ConsumerWidget {
  /// Where the router opens on its very first build, decided once by the
  /// startup bootstrap. Defaults to the public landing page (also used by
  /// tests), so there is never a splash route to mount or navigate away
  /// from — the first usable screen is the first screen.
  final String initialLocation;

  const HamroKothaApp({
    super.key,
    this.initialLocation = '/',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider(initialLocation));
    final localeCode = ref.watch(localeProvider);

    // Apply the language stored on the user document after sign-in.
    ref.listen(currentUserProvider, (_, next) {
      ref.read(localeProvider.notifier).applyRemote(next.asData?.value?.locale);
    });

    // Keeps the FCM coordinator alive for the session without rebuilding
    // the whole MaterialApp on every token/routing state change.
    return _CoordinatorScope(
      child: MaterialApp.router(
        title: 'HamroKotha',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        locale: Locale(localeCode),
        routerConfig: router,
      ),
    );
  }
}

/// Scoped listener that keeps the notification coordinator alive.
/// Watching here rebuilds only this tiny subtree, not MaterialApp.
class _CoordinatorScope extends ConsumerWidget {
  final Widget child;
  const _CoordinatorScope({required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(notificationCoordinatorProvider);
    return child;
  }
}
