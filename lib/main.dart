import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/intro.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform);
  runApp(MaterialApp(
    title: 'Subscript AI',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: const SplashScreen(),
  ));
}