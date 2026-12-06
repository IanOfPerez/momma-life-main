import 'package:flutter/material.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/mobile/screens/auth/change_password/change_password_screen.dart';
import 'package:mommolife/mobile/screens/auth/login/login_screen.dart';
import 'package:mommolife/mobile/screens/auth/register/register_screen.dart';
import 'package:mommolife/mobile/screens/splash/splash_screen.dart';
import 'package:mommolife/mobile/layouts/mobile_layout.dart';

class MobileApp extends StatelessWidget {
  const MobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MommaLife',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppColors.cream,
        useMaterial3: true,
      ),
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/change-password': (context) => const ChangePasswordScreen(),
        '/app': (context) => const MobileLayout(),
      },
    );
  }
}
