import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; // Riverpod
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'subscriptions_screen.dart';

// Providers eklendi
import '../providers/transaction_provider.dart';
import '../providers/investment_provider.dart';
import '../providers/category_provider.dart';
import '../providers/user_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends ConsumerState<HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _budgetAlerts = []; 
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool get isInvestmentsTabSelected => _tabController.index == 1;

  void refreshData() {
    ref.invalidate(openingBalanceProvider);
    ref.invalidate(transactionProvider);
    ref.invalidate(investmentProvider);
    ref.invalidate(categoryProvider);
  }

  Future<void> _checkBudgetAlerts(List<Transaction> transactions) async {
    final categories = (ref.read(categoryProvider).value ?? [])
        .where((c) => c.isExpense).toList();
    final now = DateTime.now();
    final currentMonthMap = <String, double>{};

    // Calculate current month spending per category
    for (var tx in transactions) {
      if (!tx.isExpense) continue;
      if (tx.date.year == now.year && tx.date.month == now.month) {
        final catId = tx.categoryId ?? 'unknown';
        currentMonthMap[catId] = (currentMonthMap[catId] ?? 0) + tx.amount;
      }
    }

    final newAlerts = <Map<String, dynamic>>[];
    for (var cat in categories) {
      if (cat.budgetLimit <= 0) continue;

      final spent = currentMonthMap[cat.id] ?? 0;
      final percentage = spent / cat.budgetLimit;

      if (percentage >= 0.9) {
        newAlerts.add({
          'categoryName': cat.name,
          'percentage': (percentage * 100).toInt(),
          'spent': spent,
          'limit': cat.budgetLimit,
        });
      }
    }

    if (mounted) {
      setState(() {
         _budgetAlerts = newAlerts;
      });
    }
  }

  // İşlem silme
  Future<void> _deleteTransaction(String id) async {
    await ref.read(transactionProvider.notifier).deleteTransaction(id);
  }

  // Toplam bakiyeyi hesaplama (Nakit)
  double _calculateTotalBalance(List<Transaction> transactions, double openingBalance) {
    double total = openingBalance; // Başlangıç bakiyesini ekle
    final now = DateTime.now();
    for (var tx in transactions) {
      // Gelecekteki işlemleri bakiyeye yansıtma
      if (tx.date.isAfter(now)) continue;
      
      if (tx.isExpense) {
        total -= tx.amount;
      } else {
        total += tx.amount;
      }
    }
    return total;
  }

  // Net Servet Hesaplama (Nakit + Varlıklar)
  double _calculateNetWorth(double cashBalance, double investmentsValue) {
    return cashBalance + investmentsValue;
  }

  // Başlangıç bakiyesini ayarlamak için dialog
  Future<void> _editOpeningBalance(double currentBalance) async {
    final TextEditingController amountController = TextEditingController(
      text: currentBalance > 0 ? currentBalance.toStringAsFixed(0) : '',
    );

    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Başlangıç Bakiyesi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Cüzdanınızdaki veya hesabınızdaki mevcut bakiyeyi girin. Bu tutar toplam bakiyenize direkt eklenecektir.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Tutar (₺)',
                prefixIcon: Icon(Icons.account_balance_wallet),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              final val =
                  double.tryParse(amountController.text.replaceAll(',', '.')) ??
                  0.0;
              Navigator.pop(ctx, val);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );

    if (result != null) {
      await ref.read(openingBalanceProvider.notifier).updateOpeningBalance(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Provider'ları izliyoruz
    final openingBalanceAsync = ref.watch(openingBalanceProvider);
    final openingBalance = openingBalanceAsync.value ?? 0.0;
    final transactions = ref.watch(transactionProvider).value ?? [];
    final cashBalance = _calculateTotalBalance(transactions, openingBalance); // Burası dinamik olarak tüm işlemlere tepki verecek
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bütçe Takibi'),
        centerTitle: true,
        backgroundColor: const Color(0xFF197423).withOpacity(0.1),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF197423),
          indicatorColor: const Color(0xFF197423),
          tabs: const [
            Tab(icon: Icon(Icons.account_balance_wallet), text: 'Nakit'),
            Tab(icon: Icon(Icons.trending_up), text: 'Yatırımlar'),
          ],
        ),
      ),
      body: openingBalanceAsync.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildCashTab(transactions, openingBalance), // İşlemleri arguman olarak ver
                _buildInvestmentsTab(cashBalance), // Toplam nakit arguman
              ],
            ),
    );
  }

  Widget _buildCashTab(List<Transaction> transactions, double openingBalance) {
    // Check budget alerts based on new changes (ideally this goes to Provider as well eventually, but fine here)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkBudgetAlerts(transactions);
    });
    
    final now = DateTime.now();
    final currentTransactions = transactions.where((tx) => !tx.date.isAfter(now)).toList();
    final cashBalance = _calculateTotalBalance(currentTransactions, openingBalance);
    return Column(
      children: [
                // 0. Uyarı Kartı
                StreamBuilder<User?>(
                  initialData: AuthService().currentUser,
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
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Colors.orange,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Verilerini Kaybetme!',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.orangeAccent
                                          : Colors.orange,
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
                                  const SnackBar(
                                    content: Text(
                                      'Lütfen Profil sekmesinden giriş yapın.',
                                    ),
                                  ),
                                );
                              },
                              child: const Text('Giriş Yap'),
                            ),
                          ],
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),

                // 0.5. Bütçe Uyarıları
                if (_budgetAlerts.isNotEmpty)
                  ..._budgetAlerts.map(
                    (alert) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red[200]!),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.priority_high_rounded,
                            color: Colors.red,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Dikkat: '${alert['categoryName']}' bütçen kritik!",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                  ),
                                ),
                                Text(
                                  "Harcama: %${alert['percentage']} (₺${(alert['spent'] as double).toStringAsFixed(0)} / ₺${(alert['limit'] as double).toStringAsFixed(0)})",
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close,
                              size: 20,
                              color: Colors.grey,
                            ),
                            onPressed: () {
                              setState(() {
                                _budgetAlerts.remove(alert);
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                // 1. Bölüm: Özet Kartı
                Card(
                  margin: const EdgeInsets.all(16),
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Toplam Bakiye: ₺${cashBalance.toStringAsFixed(2)}",
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: cashBalance < 0
                                    ? Colors.red
                                    : Colors.green, // Duruma göre renk
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.edit,
                                size: 20,
                                color: Colors.grey,
                              ),
                              onPressed: () => _editOpeningBalance(openingBalance),
                              tooltip: 'Başlangıç Bakiyesini Düzenle',
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const SubscriptionsScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.subscriptions),
                          label: const Text(
                            'Aboneliklerim ve Düzenli Gelirlerim',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(
                              0xFF197423,
                            ).withOpacity(0.1),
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
                  child: currentTransactions.isEmpty
                      ? const Center(child: Text("Henüz işlem eklenmedi."))
                      : ListView.builder(
                          itemCount: currentTransactions.length,
                          itemBuilder: (ctx, index) {
                            final tx = currentTransactions[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 16,
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: tx.isExpense
                                      ? Colors.red
                                      : Colors.green,
                                  radius: 30,
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: FittedBox(
                                      child: Text(
                                        '₺${tx.amount.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                title: Text(
                                  tx.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  DateFormat('dd/MM/yyyy').format(tx.date),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.grey,
                                  ),
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('İşlemi Sil'),
                                        content: const Text(
                                          'Bu işlemi silmek istediğinize emin misiniz?',
                                        ),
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
                                            child: const Text(
                                              'Sil',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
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
            );
  }

  Widget _buildInvestmentsTab(double cashBalance) {
    final investmentAsync = ref.watch(investmentProvider);
    final investmentState = investmentAsync.value;
    final investments = investmentState?.investments ?? [];
    final totalInvestmentsValue = investmentState?.totalPortfolioValue ?? 0.0;
    final netWorth = _calculateNetWorth(cashBalance, totalInvestmentsValue);

    return Column(
      children: [
        // Net Servet Kartı
        Card(
          margin: const EdgeInsets.all(16),
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const Text('Net Servet', style: TextStyle(fontSize: 16, color: Colors.grey)),
                const SizedBox(height: 8),
                Text(
                  "₺${netWorth.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: netWorth < 0 ? Colors.red : Colors.green,
                  ),
                ),
                const Divider(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        const Text('Nakit', style: TextStyle(fontSize: 14)),
                        Text('₺${cashBalance.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    Container(height: 30, width: 1, color: Colors.grey.shade300),
                    Column(
                      children: [
                        const Text('Yatırım', style: TextStyle(fontSize: 14)),
                        Text('₺${totalInvestmentsValue.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        
        // Yatırımlar Listesi
        Expanded(
          child: investments.isEmpty
              ? const Center(child: Text("Henüz yatırım eklenmedi."))
              : ListView.builder(
                  itemCount: investments.length,
                  itemBuilder: (ctx, index) {
                    final inv = investments[index];
                    final livePrice = investmentState?.livePrices[inv.name] ?? inv.averageCost;
                        
                    final currentValue = livePrice * inv.amount;
                    final totalCost = inv.averageCost * inv.amount;
                    final profit = currentValue - totalCost;
                    final profitPercentage = totalCost > 0 ? (profit / totalCost) * 100 : 0.0;
                    final isProfit = profit >= 0;

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF197423).withOpacity(0.1),
                          child: Text(inv.symbol, style: const TextStyle(color: Color(0xFF197423), fontWeight: FontWeight.bold)),
                        ),
                        title: Text(inv.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${inv.amount} Adet • Maliyet: ₺${inv.averageCost}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('₺${currentValue.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            Text(
                              '${isProfit ? '+' : ''}₺${profit.toStringAsFixed(0)} (${isProfit ? '+' : ''}%${profitPercentage.toStringAsFixed(1)})',
                              style: TextStyle(color: isProfit ? Colors.green : Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        onLongPress: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Yatırımı Sil'),
                              content: const Text('Bu yatırımı portföyünüzden silmek istediğinize emin misiniz?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
                                TextButton(
                                  onPressed: () async {
                                    await ref.read(investmentProvider.notifier).deleteInvestment(inv.id);
                                    Navigator.pop(ctx);
                                  }, 
                                  child: const Text('Sil', style: TextStyle(color: Colors.red))
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
