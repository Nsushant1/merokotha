import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hamrokotha/app.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/core/startup/app_bootstrap.dart';
import 'package:hamrokotha/features/admin/providers/ads_providers.dart';
import 'package:hamrokotha/features/auth/data/user_repository.dart';
import 'package:hamrokotha/features/customer/providers/customers_providers.dart';
import 'package:hamrokotha/features/notification/messaging_service.dart';
import 'package:hamrokotha/features/notification/notification_service.dart';
import 'package:hamrokotha/features/owner/providers/owner_providers.dart';
import 'package:hamrokotha/firebase_options.dart';
import 'package:hamrokotha/shared/widgets/mk_button.dart';

/// Single startup gate: the only loading experience in the app.
///
/// The OS launch screen (brand gradient + app icon) is visible until the
/// first Flutter frame, which is this gate's branded splash. The gate
/// runs Firebase init, session + profile resolution and first-paint
/// warm-up, then swaps itself for the real app already positioned at its
/// destination — one splash, one transition, no intermediate route, no
/// second loader.
///
/// Previous architecture blocked `runApp` on unbounded awaits, so any
/// stall (hung Firebase init, unreachable backend) froze the app on the
/// logo forever with no recourse. Every stage here is bounded, and a
/// failure surfaces a retryable error screen instead of an infinite load.
class StartupGate extends StatefulWidget {
  const StartupGate({super.key});

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  /// Bounds Firebase initialization. Without this, a hung init left the
  /// app on the launch logo permanently.
  static const _initTimeout = Duration(seconds: 10);

  /// Bounds first-paint warm-up. Destination screens keep their normal
  /// loading states as fallback, so exceeding this only costs a shimmer,
  /// never a stuck splash.
  static const _warmTimeout = Duration(seconds: 2);

  BootstrapResult? _result;
  Object? _fatal;
  bool _booting = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    if (_booting) return;
    _booting = true;

    // 1. Firebase must initialize before anything else touches it.
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(_initTimeout);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _fatal = e;
        _booting = false;
      });
      return;
    }
    if (!mounted) return;

    // 2. Non-blocking setup, identical to the previous startup path:
    // App Check never crashes startup, and notification channels are
    // I/O-bound so they run in the background.
    unawaited(
      FirebaseAppCheck.instance
          .activate(
            androidProvider:
                AndroidProvider.playIntegrity, // Change to .debug for testing
            appleProvider: AppleProvider.appAttest, // Change to .debug for testing
          )
          .catchError((_) {}),
    );
    unawaited(NotificationService().init().catchError((_) {}));

    // Must be registered after Firebase.initializeApp so the isolate that
    // receives messages while the app is backgrounded or terminated is
    // warmed correctly. Must be a top-level function — see
    // `firebaseMessagingBackgroundHandler`.
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // 3. One startup decision: synchronous cached session + a single
    // bounded profile read shared by the router and every screen.
    //
    // Riverpod containers forbid adding overrides after creation, so the
    // resolved profile is intentionally NOT injected: the router and
    // screens read it once through [currentUserProvider] themselves
    // (usually cache-served by now). One extra cached read beats a fatal
    // override-count assertion on every launch.
    final container = ProviderScope.containerOf(context);
    BootstrapResult result;
    try {
      result = await resolveBootstrap(
        userRepository: container.read(userRepositoryProvider),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _fatal = StateError('Startup failed before the home screen.');
        _booting = false;
      });
      return;
    }
    if (!mounted) return;

    // 4. Warm the destination's first paint while the splash is still up:
    // same container and providers the app will watch, so this adds no
    // duplicate reads — it just moves them earlier. Bounded and
    // failure-proof; any unexpected failure surfaces the retry screen,
    // never an eternal spinner.
    try {
      await _warmFirstPaint(container);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _fatal = StateError('Startup stalled while preparing your home.');
        _booting = false;
      });
      return;
    }
    if (!mounted) return;

    setState(() {
      _result = result;
      _booting = false;
    });
  }

  Future<void> _warmFirstPaint(ProviderContainer container) async {
    Future<void> guard(Future<dynamic> f) async {
      try {
        await f.timeout(_warmTimeout);
      } catch (_) {
        // Offline, slow or uninitialized backend: the destination screens
        // fall back to their normal loading states. Never hold the gate.
      }
    }

    await Future.wait([
      guard(container.read(activeListingsProvider.future)),
      guard(container.read(activeAdsProvider('home').future)),
      guard(container.read(ownerListingsProvider.future)),
      guard(container.read(pendingInquiryCountProvider.future)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    if (result != null) {
      // One transition: the gate is replaced by the app already positioned
      // at its destination. Nothing navigates afterward.
      return HamroKothaApp(initialLocation: result.initialLocation);
    }
    // The gate renders before HamroKothaApp (and its MaterialApp) exists,
    // so the splash/error views get a minimal MaterialApp ancestor for
    // Directionality, MediaQuery and the Material scaffold underneath.
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _fatal != null
          ? _InitErrorView(
              onRetry: () {
                setState(() => _fatal = null);
                _boot();
              },
            )
          : const _SplashView(),
    );
  }
}

/// Branded splash: the existing splash artwork and identity on the brand
/// gradient, with an honest activity indicator. Static by design — no
/// staged animations and no fake call-to-action while loading.
class _SplashView extends StatelessWidget {
  const _SplashView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/design/splash_screen_image.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: AppColors.primaryDark,
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryDark.withValues(alpha: 0.55),
                  AppColors.primaryDark.withValues(alpha: 0.15),
                  AppColors.primaryDark.withValues(alpha: 0.65),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          SafeArea(
            child: Semantics(
              label: 'Loading HamroKotha',
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(23),
                      child: Image.asset(
                        'assets/merokotha.png',
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Hamro Kotha',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'तपाईंको सपनाको घर, अब सजिलै',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const Spacer(flex: 4),
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What the user sees when startup itself fails (Firebase init, corrupt
/// install, no usable backend): a branded, retryable screen instead of an
/// eternal logo.
class _InitErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const _InitErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppColors.brandGradient,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.pagePaddingLarge),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(23),
                    child: Image.asset(
                      'assets/merokotha.png',
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  "Couldn't start HamroKotha",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Please check your internet connection and try again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.85),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                MkButton(
                  label: 'Retry',
                  prefixIcon: Icons.refresh_rounded,
                  onPressed: onRetry,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
