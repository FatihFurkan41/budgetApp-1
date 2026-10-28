import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/transaction.dart';
import '../services/database_helper.dart';
import '../repositories/transaction_repository.dart';

final transactionRepository = TransactionRepository();

final transactionProvider =
    AsyncNotifierProvider<TransactionNotifier, List<Transaction>>(
        TransactionNotifier.new);

class TransactionNotifier extends AsyncNotifier<List<Transaction>> {
  @override
  Future<List<Transaction>> build() async {
    final sub = DatabaseHelper.instance.syncUpdateStream.listen((_) {
      ref.invalidateSelf();
    });
    ref.onDispose(() => sub.cancel());

    return transactionRepository.getAllTransactions();
  }

  Future<void> addTransaction(Transaction transaction) async {
    await transactionRepository.insertTransaction(transaction);
    ref.invalidateSelf();
  }

  Future<void> updateTransaction(Transaction transaction) async {
    await transactionRepository.updateTransaction(transaction);
    ref.invalidateSelf();
  }

  Future<void> deleteTransaction(String id) async {
    await transactionRepository.deleteTransaction(id);
    ref.invalidateSelf();
  }
}
