import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/intro.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform);
  final crashes = FirebaseCrashlytics.instance;
  FlutterError.onError = crashes.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    crashes.recordError(error, stack, fatal: true);
    return true;
  };
  // Lets the Firebase console send a notification to all installs.
  FirebaseMessaging.instance.subscribeToTopic('all').ignore();
  runApp(MaterialApp(
    title: 'Subscript AI',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: const SplashScreen(),
  ));
}
