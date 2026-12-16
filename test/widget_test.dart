import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisatrack/app.dart';
import 'package:paisatrack/data/db/database_helper.dart';
import 'package:paisatrack/providers/app_state_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseHelper.instance.openForTesting(inMemoryDatabasePath);
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
  });

  testWidgets('renders dashboard and navigates across all 5 tabs',
      (WidgetTester tester) async {
    final provider = AppStateProvider(dbHelper: DatabaseHelper.instance);
    await tester.runAsync(() => provider.initialize());

    await tester.pumpWidget(
      PaisaTrackApp(
        providerOverride: provider,
        initializeOnCreate: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PaisaTrack'), findsOneWidget);
    expect(find.text('Income'), findsOneWidget);
    expect(find.text('Expenses'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.text('History'), findsWidgets);

    await tester.tap(find.text('Savings'));
    await tester.pumpAndSettle();
    expect(find.text('Actual Savings'), findsOneWidget);

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Monthly Reports'), findsOneWidget);

    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();
    expect(find.text('Overall Monthly Budget'), findsOneWidget);

    // Open Add Transaction bottom sheet
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('New Transaction'), findsOneWidget);
  });
}
