import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/features/auth/data/user_repository.dart';
import 'package:hamrokotha/shared/models/user_model.dart';

/// Result of the one-time startup bootstrap.
///
/// Computed BEFORE the first Flutter frame, then injected into the app
/// shell so the router and every provider share a single startup
/// decision. Nothing in the running app re-decides navigation or re-reads
/// the startup data, which is what used to make startup look like two
/// separate loads.
class BootstrapResult {
  /// Where the router opens on its very first build — there is no
  /// intermediate splash route in the navigation stack at all.
  final String initialLocation;

  /// Firebase Auth's synchronously cached session, if any. When this is
  /// null the user is signed out and no profile work is attempted.
  final User? cachedUser;

  /// The profile document when one was fetched. Pre-seeded into
  /// [currentUserProvider] so splash, router and screens never pay for a
  /// second startup read.
  final UserModel? initialProfile;

  const BootstrapResult({
    required this.initialLocation,
    this.cachedUser,
    this.initialProfile,
  });
}

/// Bounds the single profile fetch so a stalled backend can never hold
/// startup. Offline/cached launches typically resolve in milliseconds.
const Duration _profileTimeout = Duration(seconds: 2, milliseconds: 500);

/// Resolve the destination exactly once, before the router exists.
///
/// * Signed out (no cached session) → landing. No Firestore work at all.
/// * Signed in → read the profile document ONCE. Role, verification and
///   ban state are decided here and never re-evaluated on a second screen.
/// * Missing doc → onboarding (new user). Stalled read → shared home,
///   which every signed-in user may see; router guards and Firestore
///   rules keep protecting admin/agent-only routes and the data itself.
Future<BootstrapResult> resolveBootstrap({
  required UserRepository userRepository,
}) async {
  User? cachedUser;
  try {
    cachedUser = FirebaseAuth.instance.currentUser;
  } catch (_) {
    cachedUser = null;
  }

  if (cachedUser == null) {
    return const BootstrapResult(initialLocation: AppRoutes.landing);
  }

  UserModel? profile;
  try {
    profile = await userRepository
        .getUser(cachedUser.uid)
        .timeout(_profileTimeout);
  } catch (_) {
    // Timeout or Firestore error: land on the shared home and let the
    // existing per-screen loading/error states take over.
    return BootstrapResult(
      initialLocation: AppRoutes.home,
      cachedUser: cachedUser,
    );
  }

  final location = switch (profile) {
    null => AppRoutes.onboarding,
    final u when u.isBanned == true => AppRoutes.banned,
    final u when u.isAdmin == true => AppRoutes.adminHome,
    final u when u.isVerifiedAgent == true => AppRoutes.agentHome,
    _ => AppRoutes.home,
  };

  return BootstrapResult(
    initialLocation: location,
    cachedUser: cachedUser,
    initialProfile: profile,
  );
}
