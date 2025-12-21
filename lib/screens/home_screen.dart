import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction.dart';
import '../services/database_helper.dart'; // DB Helper'ı ekledik
import '../services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'subscriptions_screen.dart';

import '../services/voice_service.dart';
import '../services/ai_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Transaction> _transactions = [];
  bool _isLoading = true;
  
  // Voice & AI
  final VoiceService _voiceService = VoiceService();
  final AIService _aiService = AIService();
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    _refreshTransactions(); // Uygulama açılınca verileri çek
    _voiceService.init(); // Ses servisini başlat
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
  Future<void> _addNewTransaction(String title, double amount, DateTime chosenDate, bool isExpense, {String? categoryId}) async {
    final newTx = Transaction(
      id: const Uuid().v4(),
      title: title,
      amount: amount,
      date: chosenDate,
      isExpense: isExpense,
      categoryId: categoryId,
    );

    // Veritabanına yaz
    await DatabaseHelper.instance.insertTransaction(newTx);
    
    // Listeyi güncelle
    _refreshTransactions();
  }

  // Sesli Komut İşleme
  void _startVoiceCommand() {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(24),
              height: 250,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AvatarGlow( // Efekt için (Basit bir ikon şimdilik)
                    child: Icon(
                      Icons.mic,
                      size: 64,
                      color: _isListening ? Colors.red : Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _isListening ? "Dinliyor..." : "İşleniyor...",
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Örnek: 'Marketten 150 liraya alışveriş yaptım'",
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }
        );
      }
    );

    _voiceService.startListening(
      onListeningChanged: (isListening) {
        setState(() => _isListening = isListening);
        // Modal içini güncellemek için global bir state yönetimi gerekir ama
        // Basitlik adına modalı kapatıp işlemi arkada yapacağız veya
        // akış bitince modal kapanacak.
      },
      onResult: (text) async {
        Navigator.pop(context); // Dinleme bitince modalı kapat
        _processVoiceText(text);
      },
    );
  }

  Future<void> _processVoiceText(String text) async {
    if (text.isEmpty) return;

    // Loading göster
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final result = await _aiService.parseTransactionFromText(text);
      Navigator.pop(context); // Loading kapa

      if (result == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Anlaşılamadı, tekrar deneyin.')),
        );
        return;
      }

      // Onay Diyalogu
      _showConfirmationDialog(result);

    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hata: $e')),
      );
    }
  }

  void _showConfirmationDialog(Map<String, dynamic> data) async {
    final title = data['title'] ?? 'Bilinmeyen Harcama';
    final amount = (data['amount'] as num).toDouble();
    final isExpense = data['isExpense'] ?? true;
    final categoryName = data['category'] ?? 'Diğer';
    
    // Kategori eşleştirme (Basitçe isme göre ilk bulunanı alalım veya Diğer yapalım)
    // Gerçek uygulamada daha zeki bir eşleştirme gerekir.
    final categories = await DatabaseHelper.instance.getAllCategories(isExpense: isExpense);
    String? categoryId;
    
    // Basit eşleştirme
    for(var cat in categories) {
      if (cat.name.toLowerCase().contains(categoryName.toString().toLowerCase())) {
        categoryId = cat.id;
        break;
      }
    }
    // Bulamazsa 'Diğer' veya null (DatabaseHelper null ise Diğer atayabilir)

    showDialog(
      context: context, 
      builder: (ctx) => AlertDialog(
        title: const Text('Bunu mu demek istedin?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Başlık: $title'),
            Text('Tutar: ₺$amount'),
            Text('Tür: ${isExpense ? "Gider" : "Gelir"}'),
            Text('Kategori: $categoryName'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () {
              _addNewTransaction(title, amount, DateTime.now(), isExpense, categoryId: categoryId);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Kaydedildi! 🚀')),
              );
            }, 
            child: const Text('Kaydet')
          ),
        ],
      )
    );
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
      floatingActionButton: FloatingActionButton(
        onPressed: _startVoiceCommand,
        backgroundColor: const Color(0xFF197423),
        child: const Icon(Icons.mic, size: 30, color: Colors.white),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : Column(
        children: [
          // 0. Uyarı Kartı
          StreamBuilder<User?>(
            stream: AuthService().userChanges,
            builder: (context, snapshot) {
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
                style: TextStyle(
                  fontSize: 20, 
                  fontWeight: FontWeight.bold,
                  color: _totalBalance < 0 ? Colors.red : Colors.green, // Duruma göre renk
                ),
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

// Avatar Glow efekti için (Basit bir ikon wrapper)
class AvatarGlow extends StatelessWidget {
  final Widget child;
  const AvatarGlow({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.red.withOpacity(0.1),
      ),
      child: child,
    );
  }
}