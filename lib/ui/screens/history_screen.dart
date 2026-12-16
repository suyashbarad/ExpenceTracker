import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/transaction_model.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../providers/app_state_provider.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/transaction_tile.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  int? _selectedMonth; // 1..12
  int? _selectedYear;
  int? _selectedCategoryId;
  String? _selectedType; // 'expense' | 'income' | 'transfer'
  String? _selectedPaymentMethod;

  List<TransactionModel> _results = [];
  List<int> _availableYears = [];
  bool _loading = true;
  int _lastDataVersion = -1;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = context.watch<AppStateProvider>().dataVersion;
    if (version != _lastDataVersion) {
      _lastDataVersion = version;
      Future.microtask(_loadHistory);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    if (!mounted) return;
    setState(() => _loading = true);
    final state = context.read<AppStateProvider>();
    final years = await state.getDistinctYears();
    final filter = TransactionFilter(
      month: _selectedMonth,
      year: _selectedYear,
      categoryId: _selectedCategoryId,
      type: _selectedType,
      paymentMethod: _selectedPaymentMethod,
      searchQuery: _searchController.text,
    );
    final items = await state.queryHistory(filter);
    if (!mounted) return;
    setState(() {
      _availableYears = years;
      _results = items;
      _loading = false;
    });
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _selectedMonth = null;
      _selectedYear = null;
      _selectedCategoryId = null;
      _selectedType = null;
      _selectedPaymentMethod = null;
    });
    _loadHistory();
  }

  Future<void> _confirmDelete(TransactionModel tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text(
          'This will permanently remove the transaction from local storage.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<AppStateProvider>().deleteTransaction(tx);
    await _loadHistory();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final hasFilters = _selectedMonth != null ||
        _selectedYear != null ||
        _selectedCategoryId != null ||
        _selectedType != null ||
        _selectedPaymentMethod != null ||
        _searchController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          if (hasFilters)
            TextButton(
              onPressed: _clearFilters,
              child: const Text('Reset'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _loadHistory(),
              decoration: InputDecoration(
                hintText: 'Search description, category, notes, amount...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _loadHistory();
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Filter Chips Bar
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _FilterDropdownChip<int?>(
                  label: _selectedMonth == null
                      ? 'Month'
                      : DateFormat('MMM').format(DateTime(2026, _selectedMonth!)),
                  isActive: _selectedMonth != null,
                  items: [
                    const PopupMenuItem<int?>(value: null, child: Text('All Months')),
                    ...List.generate(12, (i) {
                      final m = i + 1;
                      return PopupMenuItem<int?>(
                        value: m,
                        child: Text(DateFormat('MMMM').format(DateTime(2026, m))),
                      );
                    }),
                  ],
                  onSelected: (val) {
                    setState(() => _selectedMonth = val);
                    _loadHistory();
                  },
                ),
                const SizedBox(width: 8),
                _FilterDropdownChip<int?>(
                  label: _selectedYear?.toString() ?? 'Year',
                  isActive: _selectedYear != null,
                  items: [
                    const PopupMenuItem<int?>(value: null, child: Text('All Years')),
                    ..._availableYears.map(
                      (y) => PopupMenuItem<int?>(
                        value: y,
                        child: Text(y.toString()),
                      ),
                    ),
                  ],
                  onSelected: (val) {
                    setState(() => _selectedYear = val);
                    _loadHistory();
                  },
                ),
                const SizedBox(width: 8),
                _FilterDropdownChip<String?>(
                  label: _selectedType == null
                      ? 'Type'
                      : '${_selectedType![0].toUpperCase()}${_selectedType!.substring(1)}',
                  isActive: _selectedType != null,
                  items: const [
                    PopupMenuItem<String?>(value: null, child: Text('All Types')),
                    PopupMenuItem<String?>(value: 'expense', child: Text('Expense')),
                    PopupMenuItem<String?>(value: 'income', child: Text('Income')),
                    PopupMenuItem<String?>(value: 'transfer', child: Text('Transfer')),
                  ],
                  onSelected: (val) {
                    setState(() => _selectedType = val);
                    _loadHistory();
                  },
                ),
                const SizedBox(width: 8),
                _FilterDropdownChip<int?>(
                  label: _selectedCategoryId == null
                      ? 'Category'
                      : (state.findCategoryById(_selectedCategoryId!)?.name ??
                          'Category'),
                  isActive: _selectedCategoryId != null,
                  items: [
                    const PopupMenuItem<int?>(
                      value: null,
                      child: Text('All Categories'),
                    ),
                    ...state.categories.map(
                      (cat) => PopupMenuItem<int?>(
                        value: cat.id,
                        child: Text('${cat.name} (${cat.type})'),
                      ),
                    ),
                  ],
                  onSelected: (val) {
                    setState(() => _selectedCategoryId = val);
                    _loadHistory();
                  },
                ),
                const SizedBox(width: 8),
                _FilterDropdownChip<String?>(
                  label: _selectedPaymentMethod ?? 'Payment',
                  isActive: _selectedPaymentMethod != null,
                  items: [
                    const PopupMenuItem<String?>(
                      value: null,
                      child: Text('All Methods'),
                    ),
                    ...AppConstants.paymentMethods.map(
                      (m) => PopupMenuItem<String?>(value: m, child: Text(m)),
                    ),
                  ],
                  onSelected: (val) {
                    setState(() => _selectedPaymentMethod = val);
                    _loadHistory();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _results.isEmpty
                    ? EmptyStateView(
                        icon: Icons.history_rounded,
                        title: hasFilters
                            ? 'No matching transactions'
                            : 'No transaction history yet',
                        subtitle: hasFilters
                            ? 'Try adjusting your filters or search query.'
                            : 'All your historical records stay safely stored offline.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: _results.length,
                        itemBuilder: (context, index) {
                          final tx = _results[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: TransactionTile(
                                transaction: tx,
                                category:
                                    state.findCategoryById(tx.categoryId),
                                currencySymbol: state.currencySymbol,
                                onTap: () async {
                                  await showAddTransactionSheet(
                                    context,
                                    existing: tx,
                                  );
                                  await _loadHistory();
                                },
                                onDelete: () => _confirmDelete(tx),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _FilterDropdownChip<T> extends StatelessWidget {
  final String label;
  final bool isActive;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T?> onSelected;

  const _FilterDropdownChip({
    required this.label,
    required this.isActive,
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopupMenuButton<T>(
      onSelected: onSelected,
      itemBuilder: (_) => items,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? theme.colorScheme.primary.withValues(alpha: 0.14)
              : theme.cardTheme.color,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: isActive
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: isActive
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ],
        ),
      ),
    );
  }
}
