import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction.dart';
import '../widgets/new_transaction.dart';
import '../services/database_helper.dart'; // DB Helper'ı ekledik

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Transaction> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshTransactions(); // Uygulama açılınca verileri çek
  }

  // Veritabanından verileri okuyup listeyi güncelleme
  Future<void> _refreshTransactions() async {
    setState(() => _isLoading = true);
    
    final data = await DatabaseHelper.instance.getAllTransactions();
    
    setState(() {
      _transactions = data;
      _isLoading = false;
    });
  }

  // Yeni işlem ekleme
  Future<void> _addNewTransaction(String title, double amount, DateTime chosenDate, bool isExpense) async {
    final newTx = Transaction(
      id: const Uuid().v4(),
      title: title,
      amount: amount,
      date: chosenDate,
      isExpense: isExpense,
    );

    // Veritabanına yaz
    await DatabaseHelper.instance.insertTransaction(newTx);
    
    // Listeyi güncelle
    _refreshTransactions();
  }

  // İşlem silme
  Future<void> _deleteTransaction(String id) async {
    await DatabaseHelper.instance.deleteTransaction(id);
    _refreshTransactions();
  }

  void _startAddNewTransaction(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      builder: (_) {
        return NewTransaction(_addNewTransaction);
      },
    );
  }

  // Toplam bakiyeyi hesaplama
  double get _totalBalance {
    double total = 0;
    for (var tx in _transactions) {
      if (tx.isExpense) {
        total -= tx.amount;
      } else {
        total += tx.amount;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bütçe Takibi'),
        centerTitle: true,
        backgroundColor: Colors.blueAccent.withOpacity(0.1),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : Column(
        children: [
          // 1. Bölüm: Özet Kartı
           Card(
            margin: const EdgeInsets.all(16),
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Text(
                "Toplam Bakiye: ₺${_totalBalance.toStringAsFixed(2)}", 
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          
          // 2. Bölüm: İşlem Listesi
          Expanded(
            child: _transactions.isEmpty 
            ? const Center(child: Text("Henüz işlem eklenmedi."))
            : ListView.builder(
              itemCount: _transactions.length,
              itemBuilder: (ctx, index) {
                final tx = _transactions[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: tx.isExpense ? Colors.red : Colors.green,
                      radius: 30,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: FittedBox(
                          child: Text(
                            '₺${tx.amount.toStringAsFixed(0)}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      tx.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      DateFormat('dd/MM/yyyy').format(tx.date),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.grey),
                      onPressed: () => _deleteTransaction(tx.id),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _startAddNewTransaction(context),
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}