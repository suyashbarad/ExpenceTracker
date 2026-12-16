import 'package:flutter_test/flutter_test.dart';
import 'package:paisatrack/data/db/database_helper.dart';
import 'package:paisatrack/data/models/category_model.dart';
import 'package:paisatrack/data/models/transaction_model.dart';
import 'package:paisatrack/data/repositories/budget_repository.dart';
import 'package:paisatrack/data/repositories/category_repository.dart';
import 'package:paisatrack/data/repositories/report_repository.dart';
import 'package:paisatrack/data/repositories/transaction_repository.dart';
import 'package:paisatrack/data/services/backup_service.dart';
import 'package:paisatrack/data/services/preferences_service.dart';
import 'package:paisatrack/data/services/report_generator_service.dart';
import 'package:paisatrack/providers/app_state_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper dbHelper;
  late CategoryRepository categoryRepo;
  late TransactionRepository txRepo;
  late BudgetRepository budgetRepo;
  late ReportRepository reportRepo;
  late ReportGeneratorService reportService;
  late PreferencesService prefsService;
  late BackupService backupService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dbHelper = DatabaseHelper.instance;
    await dbHelper.openForTesting(inMemoryDatabasePath);
    categoryRepo = CategoryRepository(dbHelper);
    txRepo = TransactionRepository(dbHelper);
    budgetRepo = BudgetRepository(dbHelper);
    reportRepo = ReportRepository(dbHelper);
    prefsService = PreferencesService();
    reportService = ReportGeneratorService(
      transactionRepository: txRepo,
      reportRepository: reportRepo,
    );
    backupService = BackupService(
      dbHelper: dbHelper,
      preferencesService: prefsService,
    );
  });

  tearDown(() async {
    await dbHelper.close();
  });

  test('seeds all 9 default expense categories and supports custom categories',
      () async {
    final expenses = await categoryRepo.getAll(type: 'expense');
    final names = expenses.map((c) => c.name).toSet();
    expect(
      names,
      containsAll([
        'Food',
        'Travel',
        'Petrol/Fuel',
        'Shopping',
        'Education',
        'Entertainment',
        'Bills',
        'Health',
        'Other',
      ]),
    );

    final id = await categoryRepo.insert(
      const CategoryModel(
        name: 'Subscriptions',
        type: 'expense',
        iconCode: 20,
        colorValue: 0xFF4F46E5,
        createdAt: '2026-12-01T00:00:00Z',
      ),
    );
    expect(id, greaterThan(0));

    expect(
      () => categoryRepo.insert(
        const CategoryModel(
          name: 'subscriptions',
          type: 'expense',
          iconCode: 20,
          colorValue: 0xFF4F46E5,
          createdAt: '2026-12-01T00:00:00Z',
        ),
      ),
      throwsArgumentError,
    );
  });

  test('calculates savings as income minus expenses and excludes transfers',
      () async {
    final food = (await categoryRepo.getAll(type: 'expense')).first;
    final salary = (await categoryRepo.getAll(type: 'income')).first;

    await txRepo.insert(
      TransactionModel(
        type: 'income',
        amount: 50000,
        categoryId: salary.id!,
        categoryName: salary.name,
        date: '2026-12-01',
        dateMillis: 1764547200000,
        paymentMethod: 'Bank',
        description: 'Monthly Salary',
        createdAt: '2026-12-01T09:00:00Z',
        updatedAt: '2026-12-01T09:00:00Z',
      ),
    );
    await txRepo.insert(
      TransactionModel(
        type: 'expense',
        amount: 12000,
        categoryId: food.id!,
        categoryName: food.name,
        date: '2026-12-05',
        dateMillis: 1764892800000,
        paymentMethod: 'UPI',
        description: 'Groceries',
        createdAt: '2026-12-05T10:00:00Z',
        updatedAt: '2026-12-05T10:00:00Z',
      ),
    );
    await txRepo.insert(
      const TransactionModel(
        type: 'transfer',
        amount: 10000,
        categoryId: 0,
        categoryName: 'Account Transfer',
        date: '2026-12-06',
        dateMillis: 1764979200000,
        paymentMethod: 'Bank',
        description: 'Savings account transfer',
        createdAt: '2026-12-06T10:00:00Z',
        updatedAt: '2026-12-06T10:00:00Z',
      ),
    );

    final summary = await txRepo.getMonthlySummary('2026-12');
    expect(summary.income, 50000);
    expect(summary.expenses, 12000);
    expect(summary.transfers, 10000);
    expect(summary.savings, 38000);
  });

  test('filters history by month, year, type, payment method, and search',
      () async {
    final food = (await categoryRepo.getAll(type: 'expense')).first;
    await txRepo.insert(
      TransactionModel(
        type: 'expense',
        amount: 450,
        categoryId: food.id!,
        categoryName: food.name,
        date: '2026-11-10',
        dateMillis: 1,
        paymentMethod: 'Card',
        description: 'Coffee beans',
        notes: 'Blue Tokai',
        createdAt: '2026-11-10T00:00:00Z',
        updatedAt: '2026-11-10T00:00:00Z',
      ),
    );
    await txRepo.insert(
      TransactionModel(
        type: 'expense',
        amount: 200,
        categoryId: food.id!,
        categoryName: food.name,
        date: '2026-12-10',
        dateMillis: 2,
        paymentMethod: 'Cash',
        description: 'Street food',
        createdAt: '2026-12-10T00:00:00Z',
        updatedAt: '2026-12-10T00:00:00Z',
      ),
    );

    final res = await txRepo.getFiltered(
      const TransactionFilter(
        month: 11,
        year: 2026,
        paymentMethod: 'Card',
        searchQuery: 'tokai',
      ),
    );
    expect(res.length, 1);
    expect(res.first.description, 'Coffee beans');
  });

  test('automatically generates missed past month reports on later app open',
      () async {
    final food = (await categoryRepo.getAll(type: 'expense')).first;
    final salary = (await categoryRepo.getAll(type: 'income')).first;

    await txRepo.insert(
      TransactionModel(
        type: 'income',
        amount: 30000,
        categoryId: salary.id!,
        categoryName: salary.name,
        date: '2026-10-01',
        dateMillis: 1,
        paymentMethod: 'Bank',
        description: 'Oct Salary',
        createdAt: '2026-10-01T00:00:00Z',
        updatedAt: '2026-10-01T00:00:00Z',
      ),
    );
    await txRepo.insert(
      TransactionModel(
        type: 'expense',
        amount: 8000,
        categoryId: food.id!,
        categoryName: food.name,
        date: '2026-10-15',
        dateMillis: 2,
        paymentMethod: 'UPI',
        description: 'Oct Food',
        createdAt: '2026-10-15T00:00:00Z',
        updatedAt: '2026-10-15T00:00:00Z',
      ),
    );

    // Opened in December without opening at end of October or November
    await reportService.ensureCompletedMonthReports(
      now: DateTime(2026, 12, 16),
    );

    final octReport = await reportRepo.getByYearMonth('2026-10');
    final novReport = await reportRepo.getByYearMonth('2026-11');
    expect(octReport, isNotNull);
    expect(octReport!.isFinalized, isTrue);
    expect(octReport.totalIncome, 30000);
    expect(octReport.totalExpenses, 8000);
    expect(octReport.netSavings, 22000);
    expect(octReport.highestCategory, food.name);

    expect(novReport, isNotNull);
    expect(novReport!.prevMonthExpenses, 8000);
  });

  test('budget status triggers 80% warning and 100% exceeded levels', () {
    const ok = BudgetStatus(
      label: 'Food',
      categoryId: 1,
      spent: 790,
      limit: 1000,
    );
    const warn80 = BudgetStatus(
      label: 'Food',
      categoryId: 1,
      spent: 800,
      limit: 1000,
    );
    const exceeded = BudgetStatus(
      label: 'Food',
      categoryId: 1,
      spent: 1050,
      limit: 1000,
    );
    expect(ok.level, BudgetAlertLevel.ok);
    expect(warn80.level, BudgetAlertLevel.warning80);
    expect(exceeded.level, BudgetAlertLevel.exceeded100);
  });

  test('JSON backup and restore round-trips data and rejects malformed JSON',
      () async {
    await budgetRepo.setOverallLimit('2026-12', 25000);
    final food = (await categoryRepo.getAll(type: 'expense')).first;
    await txRepo.insert(
      TransactionModel(
        type: 'expense',
        amount: 999,
        categoryId: food.id!,
        categoryName: food.name,
        date: '2026-12-12',
        dateMillis: 123,
        paymentMethod: 'UPI',
        description: 'Backup test',
        createdAt: '2026-12-12T00:00:00Z',
        updatedAt: '2026-12-12T00:00:00Z',
      ),
    );

    final backupJson = await backupService.buildBackupJson();
    await dbHelper.clearAllData();
    expect(await txRepo.getAll(), isEmpty);

    await backupService.restoreFromJsonString(backupJson);
    final restored = await txRepo.getAll();
    expect(restored.length, 1);
    expect(restored.first.description, 'Backup test');
    expect(await budgetRepo.getOverallLimit('2026-12'), 25000);

    expect(
      () => backupService.restoreFromJsonString('{not valid json'),
      throwsFormatException,
    );
  });
}
