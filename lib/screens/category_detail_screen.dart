import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../services/database_helper.dart';
import 'main_menu_screen.dart';

class CategoryDetailScreen extends StatefulWidget {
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
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  List<Transaction> _transactions = [];
  bool _isLoading = true;
  double _totalAmount = 0;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() => _isLoading = true);
    final allTransactions = await DatabaseHelper.instance.getAllTransactions();
    
    // Filtreleme
    final filtered = allTransactions.where((tx) {
      if (tx.categoryId != widget.categoryId) return false;

      if (widget.isMonthView) {
        return tx.date.year == widget.date.year && tx.date.month == widget.date.month;
      } else {
        return tx.date.year == widget.date.year;
      }
    }).toList();

    // Tarihe göre sırala (yeni tarih üstte)
    filtered.sort((a, b) => b.date.compareTo(a.date));

    double total = 0;
    for (var tx in filtered) {
      total += tx.amount;
    }

    setState(() {
      _transactions = filtered;
      _totalAmount = total;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dateFormatter = widget.isMonthView 
      ? DateFormat('MMMM yyyy', 'tr') 
      : DateFormat('yyyy', 'tr');

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(widget.categoryName, style: const TextStyle(fontSize: 16)),
            Text(
              dateFormatter.format(widget.date), 
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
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
                        widget.isExpense ? 'Toplam Harcama' : 'Toplam Gelir', 
                        style: TextStyle(color: widget.isExpense ? Colors.red[800] : Colors.green[800], fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '₺${_totalAmount.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: widget.isExpense ? Colors.red[900] : Colors.green[900],
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // Liste
                Expanded(
                  child: _transactions.isEmpty
                      ? const Center(child: Text('Bu dönemde işlem yok.'))
                      : ListView.builder(
                          itemCount: _transactions.length,
                          itemBuilder: (context, index) {
                            final tx = _transactions[index];
                            return ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Colors.transparent,
                                child: Icon(Icons.shopping_bag, color: Colors.grey), // Dinamik ikon eklenebilir
                              ),
                              title: Text(tx.note?.isNotEmpty == true ? tx.note! : tx.title),
                              subtitle: Text(DateFormat('d MMMM, HH:mm', 'tr').format(tx.date)),
                              trailing: Text(
                                '${widget.isExpense ? '-' : '+'}₺${tx.amount.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: widget.isExpense ? Colors.red : Colors.green,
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
                                _loadTransactions(); // Dönüşte güncelle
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
