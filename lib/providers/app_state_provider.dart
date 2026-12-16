import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../core/utils/date_utils_ext.dart';
import '../data/db/database_helper.dart';
import '../data/models/category_model.dart';
import '../data/models/monthly_report_model.dart';
import '../data/models/transaction_model.dart';
import '../data/repositories/budget_repository.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/report_repository.dart';
import '../data/repositories/savings_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/services/backup_service.dart';
import '../data/services/preferences_service.dart';
import '../data/services/report_generator_service.dart';
import '../data/services/widget_bridge_service.dart';

enum BudgetAlertLevel { ok, warning80, exceeded100 }

class BudgetStatus {
  final String label;
  final int? categoryId;
  final double spent;
  final double limit;

  const BudgetStatus({
    required this.label,
    required this.categoryId,
    required this.spent,
    required this.limit,
  });

  double get ratio => limit <= 0 ? 0 : spent / limit;
  double get percentage => ratio * 100;
  double get remaining => limit - spent;

  BudgetAlertLevel get level {
    if (limit <= 0) return BudgetAlertLevel.ok;
    if (ratio >= 1.0) return BudgetAlertLevel.exceeded100;
    if (ratio >= 0.8) return BudgetAlertLevel.warning80;
    return BudgetAlertLevel.ok;
  }
}

class MonthlySavingsPoint {
  final String yearMonth;
  final double income;
  final double expenses;
  final double actualSavings;
  final double? targetSavings;

  const MonthlySavingsPoint({
    required this.yearMonth,
    required this.income,
    required this.expenses,
    required this.actualSavings,
    required this.targetSavings,
  });
}

class AppStateProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper;
  final CategoryRepository _categoryRepo;
  final TransactionRepository _txRepo;
  final BudgetRepository _budgetRepo;
  final SavingsRepository _savingsRepo;
  final PreferencesService _prefsService;
  final ReportGeneratorService _reportGenerator;
  final BackupService _backupService;
  final WidgetBridgeService _widgetBridge;

  AppStateProvider({
    DatabaseHelper? dbHelper,
    PreferencesService? preferencesService,
    WidgetBridgeService? widgetBridgeService,
  })  : _dbHelper = dbHelper ?? DatabaseHelper.instance,
        _prefsService = preferencesService ?? PreferencesService(),
        _widgetBridge = widgetBridgeService ?? WidgetBridgeService(),
        _categoryRepo = CategoryRepository(dbHelper ?? DatabaseHelper.instance),
        _txRepo = TransactionRepository(dbHelper ?? DatabaseHelper.instance),
        _budgetRepo = BudgetRepository(dbHelper ?? DatabaseHelper.instance),
        _savingsRepo = SavingsRepository(dbHelper ?? DatabaseHelper.instance),
        _reportGenerator = ReportGeneratorService(
          transactionRepository:
              TransactionRepository(dbHelper ?? DatabaseHelper.instance),
          reportRepository: ReportRepository(dbHelper ?? DatabaseHelper.instance),
        ),
        _backupService = BackupService(
          dbHelper: dbHelper ?? DatabaseHelper.instance,
          preferencesService: preferencesService ?? PreferencesService(),
        );

  bool _isLoading = true;
  int _dataVersion = 0;
  String? _errorMessage;
  ThemeMode _themeMode = ThemeMode.system;
  String _currencySymbol = '₹';
  String _selectedMonth = DateUtilsExt.toYearMonth(DateTime.now());

  List<CategoryModel> _categories = [];
  MonthlySummary _monthSummary =
      const MonthlySummary(income: 0, expenses: 0, transfers: 0);
  List<TransactionModel> _recentTransactions = [];
  Map<String, double> _categoryBreakdown = {};
  Map<int, double> _categorySpendById = {};
  double? _overallBudgetLimit;
  Map<int, double> _categoryBudgetLimits = {};
  double? _savingsTarget;
  List<MonthlySavingsPoint> _savingsHistory = [];
  MonthlyReportModel? _currentReport;
  List<String> _availableMonths = [];

  bool get isLoading => _isLoading;
  int get dataVersion => _dataVersion;
  String? get errorMessage => _errorMessage;
  ThemeMode get themeMode => _themeMode;
  String get currencySymbol => _currencySymbol;
  String get selectedMonth => _selectedMonth;

  List<CategoryModel> get categories => _categories;
  List<CategoryModel> get expenseCategories =>
      _categories.where((c) => c.type == 'expense').toList();
  List<CategoryModel> get incomeCategories =>
      _categories.where((c) => c.type == 'income').toList();

  MonthlySummary get monthSummary => _monthSummary;
  List<TransactionModel> get recentTransactions => _recentTransactions;
  Map<String, double> get categoryBreakdown => _categoryBreakdown;
  Map<int, double> get categorySpendById => _categorySpendById;
  double? get overallBudgetLimit => _overallBudgetLimit;
  Map<int, double> get categoryBudgetLimits => _categoryBudgetLimits;
  double? get savingsTarget => _savingsTarget;
  List<MonthlySavingsPoint> get savingsHistory => _savingsHistory;
  MonthlyReportModel? get currentReport => _currentReport;
  List<String> get availableMonths => _availableMonths;
  WidgetBridgeService get widgetBridge => _widgetBridge;
  BackupService get backupService => _backupService;

  BudgetStatus? get overallBudgetStatus {
    if (_overallBudgetLimit == null || _overallBudgetLimit! <= 0) return null;
    return BudgetStatus(
      label: 'Monthly Budget',
      categoryId: null,
      spent: _monthSummary.expenses,
      limit: _overallBudgetLimit!,
    );
  }

  List<BudgetStatus> get categoryBudgetStatuses {
    final list = <BudgetStatus>[];
    for (final cat in expenseCategories) {
      if (cat.id == null) continue;
      final limit = _categoryBudgetLimits[cat.id!];
      if (limit != null && limit > 0) {
        list.add(
          BudgetStatus(
            label: cat.name,
            categoryId: cat.id,
            spent: _categorySpendById[cat.id!] ?? 0,
            limit: limit,
          ),
        );
      }
    }
    list.sort((a, b) => b.ratio.compareTo(a.ratio));
    return list;
  }

  List<BudgetStatus> get activeBudgetWarnings {
    final warnings = <BudgetStatus>[];
    final overall = overallBudgetStatus;
    if (overall != null && overall.level != BudgetAlertLevel.ok) {
      warnings.add(overall);
    }
    for (final item in categoryBudgetStatuses) {
      if (item.level != BudgetAlertLevel.ok) {
        warnings.add(item);
      }
    }
    return warnings;
  }

  double get remainingBalance {
    if (_overallBudgetLimit != null && _overallBudgetLimit! > 0) {
      return _overallBudgetLimit! - _monthSummary.expenses;
    }
    return _monthSummary.savings;
  }

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _themeMode = await _prefsService.getThemeMode();
      _currencySymbol = await _prefsService.getCurrencySymbol();

      final currentYm = DateUtilsExt.toYearMonth(DateTime.now());
      await _prefsService.setLastOpenedMonth(currentYm);

      // Ensure reports for any ended months are generated & stored locally
      await _reportGenerator.ensureCompletedMonthReports();

      await _refreshAllData();
      await _widgetBridge.refreshHomeWidgets();
    } catch (e) {
      _errorMessage = 'Failed to initialize local database: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectMonth(String yearMonth) async {
    if (_selectedMonth == yearMonth) return;
    _selectedMonth = yearMonth;
    await _refreshAllData();
    notifyListeners();
  }

  Future<void> _refreshAllData() async {
    _categories = await _categoryRepo.getAll();
    _monthSummary = await _txRepo.getMonthlySummary(_selectedMonth);
    _recentTransactions = await _txRepo.getByYearMonth(_selectedMonth, limit: 8);
    _categoryBreakdown =
        await _txRepo.getCategoryExpenseBreakdown(_selectedMonth);
    _categorySpendById = await _txRepo.getCategoryExpenseById(_selectedMonth);
    _overallBudgetLimit = await _budgetRepo.getOverallLimit(_selectedMonth);
    _categoryBudgetLimits =
        await _budgetRepo.getCategoryLimits(_selectedMonth);
    _savingsTarget = await _savingsRepo.getTargetForMonth(_selectedMonth);
    _currentReport = await _reportGenerator.getOrBuildReport(_selectedMonth);
    _availableMonths = await _buildAvailableMonths();
    _savingsHistory = await _buildSavingsHistory();
    _dataVersion++;
  }

  Future<List<String>> _buildAvailableMonths() async {
    final currentYm = DateUtilsExt.toYearMonth(DateTime.now());
    final earliest = await _txRepo.getEarliestTransactionMonth();
    if (earliest == null || earliest.compareTo(currentYm) > 0) {
      return [currentYm];
    }
    final months = DateUtilsExt.monthsBetweenInclusive(earliest, currentYm);
    return months.reversed.toList();
  }

  Future<List<MonthlySavingsPoint>> _buildSavingsHistory() async {
    final currentYm = DateUtilsExt.toYearMonth(DateTime.now());
    final earliest = await _txRepo.getEarliestTransactionMonth();
    final startYm = earliest ?? currentYm;
    final allMonths = DateUtilsExt.monthsBetweenInclusive(startYm, currentYm);
    final recentMonths = allMonths.length > 6
        ? allMonths.sublist(allMonths.length - 6)
        : allMonths;

    final history = <MonthlySavingsPoint>[];
    for (final ym in recentMonths) {
      final summary = await _txRepo.getMonthlySummary(ym);
      final target = await _savingsRepo.getTargetForMonth(ym);
      history.add(
        MonthlySavingsPoint(
          yearMonth: ym,
          income: summary.income,
          expenses: summary.expenses,
          actualSavings: summary.savings,
          targetSavings: target,
        ),
      );
    }
    return history;
  }

  Future<List<BudgetStatus>> addTransaction(TransactionModel tx) async {
    await _txRepo.insert(tx);
    await _reportGenerator.refreshIfCompletedMonth(tx.yearMonth);
    if (_selectedMonth != tx.yearMonth) {
      _selectedMonth = tx.yearMonth;
    }
    await _refreshAllData();
    notifyListeners();
    await _widgetBridge.refreshHomeWidgets();
    return activeBudgetWarnings;
  }

  Future<List<BudgetStatus>> updateTransaction(
    TransactionModel updated, {
    String? previousYearMonth,
  }) async {
    await _txRepo.update(updated);
    await _reportGenerator.refreshIfCompletedMonth(updated.yearMonth);
    if (previousYearMonth != null && previousYearMonth != updated.yearMonth) {
      await _reportGenerator.refreshIfCompletedMonth(previousYearMonth);
    }
    await _refreshAllData();
    notifyListeners();
    await _widgetBridge.refreshHomeWidgets();
    return activeBudgetWarnings;
  }

  Future<void> deleteTransaction(TransactionModel tx) async {
    if (tx.id == null) return;
    await _txRepo.delete(tx.id!);
    await _reportGenerator.refreshIfCompletedMonth(tx.yearMonth);
    await _refreshAllData();
    notifyListeners();
    await _widgetBridge.refreshHomeWidgets();
  }

  Future<List<TransactionModel>> queryHistory(TransactionFilter filter) {
    return _txRepo.getFiltered(filter);
  }

  Future<List<TransactionModel>> getAllTransactions() {
    return _txRepo.getAll();
  }

  Future<List<int>> getDistinctYears() {
    return _txRepo.getDistinctYears();
  }

  Future<void> addCustomCategory({
    required String name,
    required String type,
    required int iconCode,
    required int colorValue,
  }) async {
    final cat = CategoryModel(
      name: name,
      type: type,
      iconCode: iconCode,
      colorValue: colorValue,
      isDefault: false,
      createdAt: DateTime.now().toIso8601String(),
    );
    await _categoryRepo.insert(cat);
    _categories = await _categoryRepo.getAll();
    notifyListeners();
  }

  Future<void> deleteCustomCategory(int id) async {
    await _categoryRepo.delete(id);
    _categories = await _categoryRepo.getAll();
    notifyListeners();
  }

  Future<void> setOverallBudget(
    double limitAmount, {
    bool applyGlobally = true,
  }) async {
    await _budgetRepo.setOverallLimit(
      _selectedMonth,
      limitAmount,
      applyGlobally: applyGlobally,
    );
    await _refreshAllData();
    notifyListeners();
    await _widgetBridge.refreshHomeWidgets();
  }

  Future<void> setCategoryBudget(
    int categoryId,
    double limitAmount, {
    bool applyGlobally = true,
  }) async {
    await _budgetRepo.setCategoryLimit(
      _selectedMonth,
      categoryId,
      limitAmount,
      applyGlobally: applyGlobally,
    );
    await _refreshAllData();
    notifyListeners();
  }

  Future<void> removeCategoryBudget(int categoryId) async {
    await _budgetRepo.removeCategoryLimit(_selectedMonth, categoryId);
    await _refreshAllData();
    notifyListeners();
  }

  Future<void> setSavingsTarget(
    double targetAmount, {
    bool applyGlobally = true,
  }) async {
    await _savingsRepo.setTargetForMonth(
      _selectedMonth,
      targetAmount,
      applyGlobally: applyGlobally,
    );
    await _refreshAllData();
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _prefsService.setThemeMode(mode);
    notifyListeners();
  }

  Future<void> setCurrencySymbol(String symbol) async {
    _currencySymbol = symbol;
    await _prefsService.setCurrencySymbol(symbol);
    notifyListeners();
    await _widgetBridge.refreshHomeWidgets();
  }

  Future<File> createLocalJsonBackup() {
    return _backupService.saveLocalBackupFile();
  }

  Future<String> buildJsonBackupString() {
    return _backupService.buildBackupJson();
  }

  Future<void> restoreFromJsonString(String rawJson) async {
    await _backupService.restoreFromJsonString(rawJson);
    _currencySymbol = await _prefsService.getCurrencySymbol();
    await _reportGenerator.ensureCompletedMonthReports();
    await _refreshAllData();
    notifyListeners();
    await _widgetBridge.refreshHomeWidgets();
  }

  Future<File> exportTransactionsCsv() async {
    final all = await _txRepo.getAll();
    return _backupService.exportCsvFile(all);
  }

  Future<void> resetAllData() async {
    await _dbHelper.clearAllData();
    _selectedMonth = DateUtilsExt.toYearMonth(DateTime.now());
    await _refreshAllData();
    notifyListeners();
    await _widgetBridge.refreshHomeWidgets();
  }

  CategoryModel? findCategoryById(int id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  CategoryModel? findCategoryByName(String name) {
    for (final c in _categories) {
      if (c.name == name) return c;
    }
    return null;
  }
}
