import '../../data/models/transaction_model.dart';

class CsvHelper {
  CsvHelper._();

  static String escapeField(String? value) {
    if (value == null || value.isEmpty) return '';
    final needsQuotes = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  static String transactionsToCsv(List<TransactionModel> transactions) {
    final buffer = StringBuffer();
    buffer.writeln(
      'ID,Date,Type,Category,Amount,Payment Method,Description,Notes',
    );
    for (final tx in transactions) {
      buffer.writeln([
        tx.id?.toString() ?? '',
        escapeField(tx.date),
        escapeField(tx.type),
        escapeField(tx.categoryName),
        tx.amount.toStringAsFixed(2),
        escapeField(tx.paymentMethod),
        escapeField(tx.description),
        escapeField(tx.notes),
      ].join(','));
    }
    return buffer.toString();
  }
}
