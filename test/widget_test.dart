import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mommolife/app/web_app.dart';
import 'package:mommolife/app/mobile_app.dart';

void main() {
  testWidgets('MobileApp builds the splash screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MobileApp()));
    expect(find.text('MommaLife'), findsOneWidget);
    // Let the splash's 3s navigation timer fire so no timers are pending.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('WebApp builds the admin login screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: WebApp()));
    expect(find.text('Telewik Maternity Clinic'), findsOneWidget);
  });
}