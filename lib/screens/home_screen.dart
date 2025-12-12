import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction.dart';
import '../services/database_helper.dart'; // DB Helper'ı ekledik
import '../services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'subscriptions_screen.dart';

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
        backgroundColor: const Color(0xFF197423).withOpacity(0.1),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : Column(
        children: [
          // 0. Uyarı Kartı (Verilerini Kaybetme)
          StreamBuilder<User?>(
            stream: AuthService().userChanges,
            builder: (context, snapshot) {
              // Eğer kullanıcı giriş YAPMAMIŞSA göster
              if (!snapshot.hasData) {
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark 
                        ? Colors.orange.withOpacity(0.15) 
                        : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Verilerini Kaybetme!',
                              style: TextStyle(
                                fontWeight: FontWeight.bold, 
                                color: Theme.of(context).brightness == Brightness.dark ? Colors.orangeAccent : Colors.orange
                              ),
                            ),
                            const Text(
                              'Giriş yap ve yedekle.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          // Profil Sekmesine Git (index 4)
                          // MainScreen'e erişmemiz lazım, ama context'ten bunu bulmak zor olabilir.
                          // Basitçe: O sayfaya Navigate yapalım veya kullanıcıya Profile gitmesini söyleyelim.
                          // VEYA: MainScreen state'ini bulabilirsek.
                          // Şimdilik Context'in atası MainScreenState ise?
                          // Profil Sekmesine Git
                          // Basit çözüm: Kullanıcıya mesaj verelim
                          ScaffoldMessenger.of(context).showSnackBar(
                             const SnackBar(content: Text('Lütfen Profil sekmesinden giriş yapın.')),
                          );
                        }, 
                        child: const Text('Giriş Yap'),
                      )
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),

          // 1. Bölüm: Özet Kartı
           Card(
            margin: const EdgeInsets.all(16),
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Text(
                "Toplam Bakiye: ₺${_totalBalance.toStringAsFixed(2)}", 
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const SubscriptionsScreen()),
                  );
                },
                icon: const Icon(Icons.subscriptions),
                label: const Text('Aboneliklerim ve Düzenli Gelirlerim'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF197423).withOpacity(0.1),
                  foregroundColor: const Color(0xFF197423),
                  elevation: 0,
                ),
              ),
              ],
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
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('İşlemi Sil'),
                            content: const Text('Bu işlemi silmek istediğinize emin misiniz?'),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  Navigator.of(ctx).pop();
                                },
                                child: const Text('İptal'),
                              ),
                              TextButton(
                                onPressed: () {
                                  _deleteTransaction(tx.id);
                                  Navigator.of(ctx).pop();
                                },
                                child: const Text('Sil', style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                        );
                      },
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