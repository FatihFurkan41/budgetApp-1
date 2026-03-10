import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import 'transaction_provider.dart';
import 'category_provider.dart';
import '../services/database_helper.dart';

class AnalysisState {
  final DateTime selectedDate;
  final bool isMonthView;
  final bool showExpense;
  final List<Category> categories;
  final Map<String, double> expenseTotals;
  final Map<String, double> incomeTotals;
  final double totalExpense;
  final double totalIncome;

  AnalysisState({
    required this.selectedDate,
    required this.isMonthView,
    required this.showExpense,
    required this.categories,
    required this.expenseTotals,
    required this.incomeTotals,
    required this.totalExpense,
    required this.totalIncome,
  });

  AnalysisState copyWith({
    DateTime? selectedDate,
    bool? isMonthView,
    bool? showExpense,
    List<Category>? categories,
    Map<String, double>? expenseTotals,
    Map<String, double>? incomeTotals,
    double? totalExpense,
    double? totalIncome,
  }) {
    return AnalysisState(
      selectedDate: selectedDate ?? this.selectedDate,
      isMonthView: isMonthView ?? this.isMonthView,
      showExpense: showExpense ?? this.showExpense,
      categories: categories ?? this.categories,
      expenseTotals: expenseTotals ?? this.expenseTotals,
      incomeTotals: incomeTotals ?? this.incomeTotals,
      totalExpense: totalExpense ?? this.totalExpense,
      totalIncome: totalIncome ?? this.totalIncome,
    );
  }
}

class AnalysisController extends Notifier<AnalysisState> {
  @override
  AnalysisState build() {
    // Initial state
    final initialState = AnalysisState(
      selectedDate: DateTime.now(),
      isMonthView: true,
      showExpense: true,
      categories: [],
      expenseTotals: {},
      incomeTotals: {},
      totalExpense: 0,
      totalIncome: 0,
    );

    // Watch providers so it rebuilds when data changes
    final transactionsAsync = ref.watch(transactionProvider);
    final categoriesAsync = ref.watch(categoryProvider);

    final transactions = transactionsAsync.value ?? [];
    final categories = categoriesAsync.value ?? [];

    final sub = DatabaseHelper.instance.syncUpdateStream.listen((_) {
      ref.invalidateSelf();
    });
    ref.onDispose(() => sub.cancel());

    return _processData(initialState, transactions, categories);
  }

  AnalysisState _processData(AnalysisState currentState, List<Transaction> transactions, List<Category> categories) {
    double expTotal = 0;
    double incTotal = 0;
    Map<String, double> expenses = {};
    Map<String, double> incomes = {};

    for (var tx in transactions) {

      bool inRange = false;
      if (currentState.isMonthView) {
        if (tx.date.year == currentState.selectedDate.year && tx.date.month == currentState.selectedDate.month) {
          inRange = true;
        }
      } else {
        if (tx.date.year == currentState.selectedDate.year) {
          inRange = true;
        }
      }

      if (inRange) {
        // Gelecekteki işlemler analiz ekranına dahil edilmez
        if (tx.date.isAfter(DateTime.now())) continue;

        if (tx.isExpense) {
          expTotal += tx.amount;
          expenses[tx.categoryId ?? 'unknown'] = (expenses[tx.categoryId ?? 'unknown'] ?? 0) + tx.amount;
        } else {
          incTotal += tx.amount;
          incomes[tx.categoryId ?? 'unknown'] = (incomes[tx.categoryId ?? 'unknown'] ?? 0) + tx.amount;
        }
      }
    }

    return currentState.copyWith(
      categories: categories,
      expenseTotals: expenses,
      incomeTotals: incomes,
      totalExpense: expTotal,
      totalIncome: incTotal,
    );
  }

  void toggleMonthView(bool isMonth) {
    if (state.isMonthView == isMonth) return;
    
    final newState = state.copyWith(isMonthView: isMonth);
    state = _recalculate(newState);
  }

  void toggleExpenseView(bool isExpense) {
    if (state.showExpense == isExpense) return;
    
    final newState = state.copyWith(showExpense: isExpense);
    state = _recalculate(newState);
  }

  void changeDate(int offset) {
    DateTime newDate;
    if (state.isMonthView) {
      newDate = DateTime(state.selectedDate.year, state.selectedDate.month + offset);
    } else {
      newDate = DateTime(state.selectedDate.year + offset);
    }
    
    final newState = state.copyWith(selectedDate: newDate);
    state = _recalculate(newState);
  }

  AnalysisState _recalculate(AnalysisState newState) {
    final transactions = ref.read(transactionProvider).value ?? [];
    final categories = ref.read(categoryProvider).value ?? [];
    return _processData(newState, transactions, categories);
  }
}

final analysisProvider = NotifierProvider<AnalysisController, AnalysisState>(
  AnalysisController.new,
);
