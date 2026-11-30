import 'dart:async';
import 'dart:developer' as developer;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/core/router/app_router.dart';
import 'package:hamrokotha/features/auth/data/user_repository.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/notification/messaging_service.dart';

part 'notification_providers.g.dart';

/// Bridges [MessagingService] to auth state and navigation.
///
/// Kept alive for the whole session so a notification tap at any point after
/// sign-in can route into the right conversation.
@Riverpod(keepAlive: true)
class NotificationCoordinator extends _$NotificationCoordinator {
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<ChatNotificationPayload>? _openSub;
  String? _uid;
  String? _token;

  @override
  void build() {
    final auth = ref.watch(authStateProvider);
    final uid = auth.value?.uid;

    ref.onDispose(() {
      _tokenRefreshSub?.cancel();
      _openSub?.cancel();
    });

    // Registering the token requires a user doc, so it waits for sign-in.
    if (uid != _uid) {
      _uid = uid;
      unawaited(uid == null ? _onSignOut() : _onSignIn(uid));
    }

    return;
  }

  Future<void> _onSignIn(String uid) async {
    // The Settings push switch opts out for the session: no foreground
    // handling and no token registration until it is turned back on.
    if (!ref.read(pushNotificationsProvider)) return;

    final service = MessagingService.instance;
    await service.start();

    _openSub ??= service.onOpenChatRequest.listen(_openChat);

    final token = await service.deviceToken();
    if (token == null) return;
    _token = token;
    await _saveToken(uid, token);

    _tokenRefreshSub?.cancel();
    _tokenRefreshSub = service.onTokenRefresh.listen((fresh) async {
      if (fresh == _token) return;
      final previous = _token;
      _token = fresh;
      await _saveToken(uid, fresh, previousToken: previous);
    });
  }

  Future<void> _saveToken(
    String uid,
    String token, {
    String? previousToken,
  }) async {
    // Token rotation must not undo an explicit opt-out.
    if (!ref.read(pushNotificationsProvider)) return;
    try {
      await ref
          .read(userRepositoryProvider)
          .registerFcmToken(uid, token, previousToken: previousToken);
    } catch (e) {
      // Push simply stays silent for this device; must never break sign-in.
      developer.log('FCM token save failed: $e', name: 'merokotha.push');
    }
  }

  Future<void> _onSignOut() async {
    _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    _token = null;
    // Stop FCM/local-tap listeners so a signed-out device never surfaces the
    // previous account's messages. They are re-registered on next sign-in.
    MessagingService.instance.stop();
  }

  /// Route a notification tap into the conversation it refers to.
  void _openChat(ChatNotificationPayload payload) {
    final uid = _uid;
    if (uid == null) return; // signed out — the tap is meaningless

    try {
      ref
          .read(appRouterProvider(AppRoutes.home))
          .go(AppRoutes.chatThread.replaceAll(':chatId', payload.chatId));
    } catch (e) {
      developer.log('FCM deep link failed: $e', name: 'merokotha.push');
    }
  }

  /// Called by the chat thread so pushes for the open conversation are
  /// suppressed.
  void setActiveChat(String? chatId) {
    MessagingService.instance.activeChatId = chatId;
  }
}

/// Master push-notification switch (Settings → Notifications).
///
/// Session-scoped, defaults to enabled: the coordinator registers the FCM
/// token on every sign-in, so a fresh session always starts receiving.
/// Disabling unregisters + deletes this device's token and stops foreground
/// handling; the coordinator will not re-register (including on token
/// rotation) until the user turns it back on.
final pushNotificationsProvider =
    NotifierProvider<PushNotificationsNotifier, bool>(
      PushNotificationsNotifier.new,
    );

class PushNotificationsNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  Future<void> setEnabled(bool enabled) async {
    if (state == enabled) return;
    final uid = ref.read(authStateProvider).value?.uid;
    final service = MessagingService.instance;
    try {
      if (enabled) {
        await service.start();
        final token = await service.deviceToken();
        if (uid != null && token != null) {
          await ref
              .read(userRepositoryProvider)
              .registerFcmToken(uid, token);
        }
      } else {
        if (uid != null) {
          final token = await service.deviceToken();
          if (token != null) {
            try {
              await ref
                  .read(userRepositoryProvider)
                  .unregisterFcmToken(uid, token);
            } catch (_) {
              // Best-effort: the token delete below still stops delivery.
            }
          }
          try {
            await FirebaseMessaging.instance.deleteToken();
          } catch (_) {
            // Best-effort (e.g. no Play Services on this device).
          }
        }
        service.stop();
      }
    } catch (_) {
      // Best-effort: the switch still reflects the user's choice for
      // this session, and the coordinator honors it on the next event.
    }
    state = enabled;
  }
}
