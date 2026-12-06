import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mommolife/app/web_app.dart';
import 'package:mommolife/app/mobile_app.dart';
import 'package:mommolife/core/services/notification_service.dart';
import 'package:mommolife/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {
    debugPrint('Firebase not configured — running in mock-data mode.');
  }

  final notificationService = NotificationService();
  await notificationService.initialize();

  // Web defaults to the admin surface. Append `?surface=mobile` to the local
  // URL to run the patient app in a browser for testing/demo (use a different
  // port from the admin tab so the two Firebase Auth sessions do not share
  // browser storage). On Android/iOS the mobile surface is always used.
  final showMobile =
      !kIsWeb || Uri.base.queryParameters['surface'] == 'mobile';
  runApp(ProviderScope(
    child: showMobile ? const MobileApp() : const WebApp(),
  ));
}