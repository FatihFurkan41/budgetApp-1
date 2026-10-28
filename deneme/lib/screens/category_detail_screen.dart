import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import 'main_menu_screen.dart';
import '../providers/transaction_provider.dart';

class CategoryDetailScreen extends ConsumerWidget {
  final String categoryId;
  final String categoryName;
  final DateTime date;
  final bool isMonthView; // true: Aylık, false: Yıllık
  final bool isExpense;

  const CategoryDetailScreen({
    super.key,
    required this.categoryId,
    required this.categoryName,
    required this.date,
    required this.isMonthView,
    required this.isExpense,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 1. İşlemleri dinle
    final allTransactions = ref.watch(transactionProvider).value ?? [];

    // Filtreleme
    final filtered = allTransactions.where((tx) {
      if (tx.categoryId != categoryId) return false;

      if (isMonthView) {
        return tx.date.year == date.year && tx.date.month == date.month;
      } else {
        return tx.date.year == date.year;
      }
    }).toList();

    // Tarihe göre sırala (yeni tarih üstte)
    filtered.sort((a, b) => b.date.compareTo(a.date));

    double totalAmount = 0;
    for (var tx in filtered) {
      totalAmount += tx.amount;
    }

    final dateFormatter = isMonthView 
      ? DateFormat('MMMM yyyy', 'tr') 
      : DateFormat('yyyy', 'tr');

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(categoryName, style: const TextStyle(fontSize: 16)),
            Text(
              dateFormatter.format(date), 
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: Column(
              children: [
                // Özet Kartı
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.blueAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        isExpense ? 'Toplam Harcama' : 'Toplam Gelir', 
                        style: TextStyle(color: isExpense ? Colors.red[800] : Colors.green[800], fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '₺${totalAmount.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: isExpense ? Colors.red[900] : Colors.green[900],
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // Liste
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(child: Text('Bu dönemde işlem yok.'))
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final tx = filtered[index];
                            return ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Colors.transparent,
                                child: Icon(Icons.shopping_bag, color: Colors.grey), // Dinamik ikon eklenebilir
                              ),
                              title: Text(tx.note?.isNotEmpty == true ? tx.note! : tx.title),
                              subtitle: Text(DateFormat('d MMMM, HH:mm', 'tr').format(tx.date)),
                              trailing: Text(
                                '${isExpense ? '-' : '+'}₺${tx.amount.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: isExpense ? Colors.red : Colors.green,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => MainMenuScreen(transactionToEdit: tx),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

