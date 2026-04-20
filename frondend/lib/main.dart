import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frondend/firebase_options.dart';
import 'dart:developer';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:frondend/screens/welcome/welcome_screen.dart';
import 'package:frondend/screens/home/home_screen.dart';
import 'package:frondend/constants.dart';
import 'dart:ui' as ui;

import 'providers/chat_provider.dart';
import 'providers/diary_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final systemLocale = ui.PlatformDispatcher.instance.locale.toString(); 
  await initializeDateFormatting(systemLocale, null);
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  log("🔥 Firebase 初始化成功！");

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => DiaryProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Mental Health App',
        theme: ThemeData(
          primaryColor: cPrimaryColor,
          scaffoldBackgroundColor: Colors.white,
        ),
        home: StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context, snapshot) {
            // Show loading while checking auth state
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }
            // User is logged in
            if (snapshot.hasData) {
              return const HomeScreen();
            }
            // User is not logged in
            return const WelcomeScreen();
          },
        ),
      ),
    );
  }
}
