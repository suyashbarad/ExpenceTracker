import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/date_utils_ext.dart';
import '../../providers/app_state_provider.dart';
import '../widgets/add_transaction_sheet.dart';
import 'budgets_screen.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'reports_screen.dart';
import 'savings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  StreamSubscription<String>? _quickAddSub;
  String _lastActiveMonth = DateUtilsExt.toYearMonth(DateTime.now());
  bool _checkedInitialQuickAdd = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = context.read<AppStateProvider>();
    state.widgetBridge.initialize();
    _quickAddSub = state.widgetBridge.quickAddStream.listen(_openQuickAdd);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_checkedInitialQuickAdd) {
      _checkedInitialQuickAdd = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final initialType =
            await context.read<AppStateProvider>().widgetBridge.consumeInitialQuickAdd();
        if (initialType != null && mounted) {
          _openQuickAdd(initialType);
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final nowMonth = DateUtilsExt.toYearMonth(DateTime.now());
      if (nowMonth != _lastActiveMonth) {
        _lastActiveMonth = nowMonth;
        context.read<AppStateProvider>().initialize();
      }
    }
  }

  void _openQuickAdd(String type) {
    if (!mounted) return;
    showAddTransactionSheet(context, initialType: type);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _quickAddSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();

    if (state.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded, size: 48),
                const SizedBox(height: 12),
                Text(
                  state.errorMessage!,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: state.initialize,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final screens = [
      DashboardScreen(
        key: const ValueKey('tab_dashboard'),
        onNavigateToHistory: () => setState(() => _currentIndex = 1),
        onNavigateToBudgets: () => setState(() => _currentIndex = 4),
      ),
      const HistoryScreen(key: ValueKey('tab_history')),
      const SavingsScreen(key: ValueKey('tab_savings')),
      const ReportsScreen(key: ValueKey('tab_reports')),
      const BudgetsScreen(key: ValueKey('tab_budgets')),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: screens[_currentIndex],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showAddTransactionSheet(context),
        tooltip: 'Add Transaction',
        child: const Icon(Icons.add_rounded, size: 26),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings_rounded),
            label: 'Savings',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.speed_outlined),
            selectedIcon: Icon(Icons.speed_rounded),
            label: 'Budgets',
          ),
        ],
      ),
    );
  }
}
