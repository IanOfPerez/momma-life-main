import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mommolife/web/widgets/add_patient_dialog.dart';
import 'package:mommolife/web/widgets/ui/themed_switch.dart';

void main() {
  testWidgets('AddPatientDialog builds without exceptions', (tester) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showAddPatientDialog(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final exception = tester.takeException();
    if (exception != null) fail('Dialog threw: $exception');
    expect(find.text('Add New Patient', skipOffstage: false), findsWidgets);

    // Toggle the pregnancy switch to exercise the pregnancy section, which
    // shows a third unbounded-width-dropdown regression (Risk Level).
    final pregnantSwitch = find.byType(ThemedSwitch);
    await tester.ensureVisible(pregnantSwitch);
    await tester.pumpAndSettle();
    await tester.tap(pregnantSwitch);
    await tester.pumpAndSettle();
    expect(find.text('Pregnancy Information', skipOffstage: false),
        findsOneWidget);

    final pregnancyException = tester.takeException();
    if (pregnancyException != null) {
      fail('Pregnancy section threw: $pregnancyException');
    }
  });
}