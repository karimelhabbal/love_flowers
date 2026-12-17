import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'app/di/injection_container.dart';
import 'core/network/supabase_provider.dart';
import 'core/notifications/fcm_service.dart';
import 'core/web/path_url_strategy.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configurePathUrlStrategy();
  await initializeDateFormatting('ar_EG');

  var firebaseReady = false;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      firebaseReady = true;
    } catch (error) {
      debugPrint('Firebase initialization failed: $error');
    }
  }

  await initDependencies();
  runApp(const LoveFlowersApp());
  if (firebaseReady &&
      defaultTargetPlatform == TargetPlatform.android &&
      sl<SupabaseProvider>().client != null) {
    unawaited(
      sl<FcmService>().start().catchError((Object error) {
        debugPrint('FCM startup failed: $error');
      }),
    );
  }
}
