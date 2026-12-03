import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/router/app_router.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

/// Registers the device FCM token with Supabase and routes notification taps.
class FcmService {
  FcmService(this._client, this._router);

  final SupabaseClient _client;
  final AppRouter _router;

  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  String? _currentToken;

  Future<void> start() async {
    final messaging = FirebaseMessaging.instance;
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    _authSubscription = _client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.signedIn ||
          state.event == AuthChangeEvent.tokenRefreshed) {
        unawaited(_register());
      }
    });
    _tokenSubscription = messaging.onRegistered.listen(_saveToken);
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      _openOrder,
    );
    final initial = await messaging.getInitialMessage();
    if (initial != null) _openOrder(initial);

    if (_client.auth.currentUser != null) {
      await _register();
    }
  }

  Future<void> _register() async {
    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      await FirebaseMessaging.instance.register();
    } catch (error) {
      debugPrint('FCM registration failed: $error');
    }
  }

  Future<void> _saveToken(String token) async {
    _currentToken = token;
    if (_client.auth.currentUser == null) return;
    final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
    try {
      await _client.rpc(
        'register_device_token',
        params: <String, dynamic>{'p_token': token, 'p_platform': platform},
      );
    } catch (error) {
      debugPrint('FCM token registration failed: $error');
    }
  }

  /// Removes this device's token while the session is still valid, so a
  /// signed-out phone stops receiving that account's order notifications.
  Future<void> unregisterCurrentDevice() async {
    final token = _currentToken;
    if (token == null || token.isEmpty) return;
    if (_client.auth.currentUser == null) return;
    try {
      await _client.from('device_tokens').delete().eq('token', token);
    } catch (error) {
      debugPrint('FCM token cleanup failed: $error');
    }
  }

  void _openOrder(RemoteMessage message) {
    final orderId = message.data['order_id'] ?? message.data['orderId'] ?? '';
    if (orderId is String && orderId.isNotEmpty) {
      _router.router.push('/orders/$orderId');
    }
  }

  Future<void> dispose() async {
    await _authSubscription?.cancel();
    await _tokenSubscription?.cancel();
    await _openedSubscription?.cancel();
  }
}
