import '../../core/utils/date_utils_ext.dart';
import '../models/monthly_report_model.dart';
import '../repositories/report_repository.dart';
import '../repositories/transaction_repository.dart';

class ReportGeneratorService {
  final TransactionRepository _txRepo;
  final ReportRepository _reportRepo;

  ReportGeneratorService({
    required TransactionRepository transactionRepository,
    required ReportRepository reportRepository,
  })  : _txRepo = transactionRepository,
        _reportRepo = reportRepository;

  /// Generates and preserves reports for all completed months up to [now] - 1 month.
  /// Handles cases where the app was not opened on the last day of a month.
  Future<void> ensureCompletedMonthReports({DateTime? now}) async {
    final current = now ?? DateTime.now();
    final currentYm = DateUtilsExt.toYearMonth(current);
    final lastCompletedYm = DateUtilsExt.previousYearMonth(currentYm);

    final earliestYm = await _txRepo.getEarliestTransactionMonth();
    if (earliestYm == null) return;
    if (earliestYm.compareTo(lastCompletedYm) > 0) return;

    final months =
        DateUtilsExt.monthsBetweenInclusive(earliestYm, lastCompletedYm);
    for (final ym in months) {
      final existing = await _reportRepo.getByYearMonth(ym);
      if (existing == null || !existing.isFinalized) {
        final generated = await buildReportForMonth(ym, isFinalized: true);
        await _reportRepo.upsert(generated);
      }
    }
  }

  /// Recomputes a persisted report if a historical month's transactions changed.
  Future<void> refreshIfCompletedMonth(
    String yearMonth, {
    DateTime? now,
  }) async {
    final currentYm = DateUtilsExt.toYearMonth(now ?? DateTime.now());
    if (yearMonth.compareTo(currentYm) < 0) {
      final report = await buildReportForMonth(yearMonth, isFinalized: true);
      await _reportRepo.upsert(report);
    }
  }

  Future<MonthlyReportModel> getOrBuildReport(
    String yearMonth, {
    DateTime? now,
  }) async {
    final currentYm = DateUtilsExt.toYearMonth(now ?? DateTime.now());
    if (yearMonth.compareTo(currentYm) < 0) {
      final existing = await _reportRepo.getByYearMonth(yearMonth);
      if (existing != null) return existing;
      final generated = await buildReportForMonth(yearMonth, isFinalized: true);
      await _reportRepo.upsert(generated);
      return generated;
    }
    return buildReportForMonth(yearMonth, isFinalized: false);
  }

  Future<MonthlyReportModel> buildReportForMonth(
    String yearMonth, {
    required bool isFinalized,
  }) async {
    final summary = await _txRepo.getMonthlySummary(yearMonth);
    final prevYm = DateUtilsExt.previousYearMonth(yearMonth);
    final prevSummary = await _txRepo.getMonthlySummary(prevYm);
    final breakdown = await _txRepo.getCategoryExpenseBreakdown(yearMonth);
    final daily = await _txRepo.getDailyExpenseTotals(yearMonth);

    String? highestCategory;
    double highestAmount = 0;
    for (final entry in breakdown.entries) {
      if (entry.value > highestAmount) {
        highestAmount = entry.value;
        highestCategory = entry.key;
      }
    }

    return MonthlyReportModel(
      yearMonth: yearMonth,
      totalIncome: summary.income,
      totalExpenses: summary.expenses,
      netSavings: summary.savings,
      highestCategory: highestCategory,
      highestCategoryAmount: highestAmount,
      categoryBreakdown: breakdown,
      dailySpending: daily,
      prevMonthExpenses: prevSummary.expenses,
      prevMonthIncome: prevSummary.income,
      generatedAt: DateTime.now().toIso8601String(),
      isFinalized: isFinalized,
    );
  }
}
