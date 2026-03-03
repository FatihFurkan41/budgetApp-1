import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../services/database_helper.dart';
import 'category_detail_screen.dart';

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _isMonthView = true; // true: Month, false: Year
  bool _showExpense = true; // true: Gider, false: Gelir
  List<Transaction> _allTransactions = [];
  List<Category> _categories = [];
  Map<String, double> _categoryTotals = {};
  double _totalExpense = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    // 1. İşlemleri Çek
    final transactions = await DatabaseHelper.instance.getAllTransactions();
    // 2. Kategorileri Çek (Sadece giderler için analiz yapıyoruz şuanlık, user isteği genelde gider analizi olur)
    // Ancak her kategoriye ihtiyacımız var çünkü transactionlar categoryId tutuyor.
    final categories = await DatabaseHelper.instance.getAllCategories(isExpense: true);
    final incomeCategories = await DatabaseHelper.instance.getAllCategories(isExpense: false);
    
    final allCats = [...categories, ...incomeCategories];

    // 3. Verileri İşle
    _processData(transactions, allCats);
  }

  void _processData(List<Transaction> transactions, List<Category> categories) {
    double total = 0;
    Map<String, double> totals = {};

    for (var tx in transactions) {
      // Toggle durumuna göre filtrele (Gelir mi Gider mi?)
      if (tx.isExpense != _showExpense) continue;

      bool inRange = false;
      if (_isMonthView) {
        if (tx.date.year == _selectedDate.year && tx.date.month == _selectedDate.month) {
          inRange = true;
        }
      } else {
        if (tx.date.year == _selectedDate.year) {
          inRange = true;
        }
      }

      if (inRange) {
        total += tx.amount;
        totals[tx.categoryId ?? 'unknown'] = (totals[tx.categoryId ?? 'unknown'] ?? 0) + tx.amount;
      }
    }

    setState(() {
      _allTransactions = transactions;
      _categories = categories;
      _categoryTotals = totals;
      _totalExpense = total;
      _isLoading = false;
    });
  }

  void _changeDate(int offset) {
    setState(() {
      if (_isMonthView) {
        _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + offset);
      } else {
        _selectedDate = DateTime(_selectedDate.year + offset);
      }
      _isLoading = true; 
    });
    // Yeniden işlemeye gerek yok aslında, sadece filtre değişti ama temiz olsun diye loadData çağırabiliriz
    // veya sadece processData çağırabiliriz ama tx listesi elimizde.
    _processData(_allTransactions, _categories);
  }

  bool get _canGoForward {
    final now = DateTime.now();
    if (_isMonthView) {
      return _selectedDate.year < now.year || 
             (_selectedDate.year == now.year && _selectedDate.month < now.month);
    } else {
      return _selectedDate.year < now.year;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analiz'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Hedef Belirle',
            onPressed: () => _showBudgetBottomSheet(context),
          ),
        ],
      ),
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const TabBar(
              labelColor: Colors.blue,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.blue,
              tabs: [
                Tab(text: 'Harcama Analizi'),
                Tab(text: 'Bütçe Durumu'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // TAB 1: Mevcut Analiz Görünümü
                  Column(
                    children: [
                      // 1. Ay/Yıl Toggle & Tarih
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: [
                                      _buildToggleItem('Ay', true),
                                      _buildToggleItem('Yıl', false),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: _showExpense ? Colors.red[50] : Colors.green[50],
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: _showExpense ? Colors.red.withOpacity(0.3) : Colors.green.withOpacity(0.3)),
                                  ),
                                  child: Row(
                                    children: [
                                      _buildTypeToggleItem('Gider', true),
                                      _buildTypeToggleItem('Gelir', false),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Tarih Seçici
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.chevron_left),
                                onPressed: () => _changeDate(-1),
                              ),
                              Text(
                                _isMonthView 
                                  ? DateFormat('MMMM yyyy', 'tr').format(_selectedDate)
                                  : DateFormat('yyyy', 'tr').format(_selectedDate),
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.chevron_right, 
                                  color: _canGoForward ? null : Colors.grey,
                                ),
                                onPressed: _canGoForward ? () => _changeDate(1) : null,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Pasta Grafik
                        Expanded(
                          flex: 4,
                          child: _totalExpense == 0 
                            ? const Center(child: Text("Bu dönemde veri yok"))
                            : Stack(
                                alignment: Alignment.center,
                                children: [
                                  PieChart(
                                    PieChartData(
                                      sectionsSpace: 2,
                                      centerSpaceRadius: 60,
                                      sections: _getSections(),
                                    ),
                                  ),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text('Toplam'),
                                      Text(
                                        '₺${_totalExpense.toStringAsFixed(0)}',
                                        style: TextStyle(
                                          fontSize: 20, 
                                          fontWeight: FontWeight.bold,
                                          color: _showExpense ? Colors.red : Colors.green,
                                        ),
                                      ),
                                    ],
                                  )
                                ],
                              ),
                        ),

                        const SizedBox(height: 10),

                        // Kategori Listesi
                        Expanded(
                          flex: 5,
                          child: ListView.separated(
                            itemCount: _categoryTotals.length,
                            separatorBuilder: (c, i) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final catId = _categoryTotals.keys.elementAt(index);
                              final amount = _categoryTotals[catId]!;
                              final category = _categories.firstWhere(
                                (c) => c.id == catId,
                                orElse: () => Category(id: 'unknown', name: 'Bilinmeyen', icon: 'help', color: 0xFF9E9E9E, isExpense: true),
                              );
                              final percentage = (amount / _totalExpense * 100);

                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Color(category.color).withOpacity(0.2),
                                  child: Icon(IconData(
                                    _getIconDataCode(category.icon), 
                                    fontFamily: 'MaterialIcons'), 
                                    color: Color(category.color),
                                  ),
                                ),
                                title: Text(category.name),
                                subtitle: Text('%${percentage.toStringAsFixed(1)}'),
                                trailing: Text(
                                  '${_showExpense ? '-' : '+'}₺${amount.toStringAsFixed(0)}',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: _showExpense ? Colors.red : Colors.green),
                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => CategoryDetailScreen(
                                        categoryId: catId,
                                        categoryName: category.name,
                                        date: _selectedDate,
                                        isMonthView: _isMonthView,
                                        isExpense: _showExpense,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                    ],
                  ),

                  // TAB 2: Bütçe Durumu
                  _buildBudgetStatusTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleItem(String text, bool isMonth) {
    final isSelected = _isMonthView == isMonth;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _isMonthView = isMonth;
            _isLoading = true; // Trigger re-process
          });
          _processData(_allTransactions, _categories);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            boxShadow: isSelected ? [BoxShadow(color: Colors.black12, blurRadius: 4)] : [],
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.blue : Colors.grey,
            ),
          ),
        ),
      ),
    );
  }

  List<PieChartSectionData> _getSections() {
    return _categoryTotals.entries.map((entry) {
      final category = _categories.firstWhere(
        (c) => c.id == entry.key,
        orElse: () => Category(id: 'unknown', name: '?', icon: 'help', color: 0xFF9E9E9E, isExpense: true),
      );
      final percentage = (entry.value / _totalExpense * 100);
      
      return PieChartSectionData(
        color: Color(category.color),
        value: entry.value,
        title: '${percentage.toInt()}%',
        radius: 50,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  int _getIconDataCode(String iconName) {
    // Basic mapping, should ideally be shared utility
    switch (iconName) {
      case 'local_grocery_store': return 0xe3a0; // Icons.local_grocery_store.codePoint
      case 'local_cafe': return 0xe392;
      case 'directions_bus': return 0xe1d5;
      case 'school': return 0xe55d;
      case 'receipt_long': return 0xef6e;
      case 'sports_esports': return 0xe5d6;
      case 'subscriptions': return 0xe605;
      case 'checkroom': return 0xf149;
      case 'more_horiz': return 0xe402;
      default: return 0xe148; // Icons.category
    }
  }
  Widget _buildTypeToggleItem(String text, bool isExpense) {
    final isSelected = _showExpense == isExpense;
    Color activeColor = isExpense ? Colors.red : Colors.green;
    
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _showExpense = isExpense;
            _isLoading = true;
          });
          _processData(_allTransactions, _categories);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : Colors.black54,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  void _showBudgetBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        // Only show expense categories for budgeting
        final expenseCategories = _categories.where((c) => c.isExpense).toList();
        
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, controller) {
            return Column(
              children: [
                const SizedBox(height: 16),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    'Bütçe Hedefleri Belirle',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: controller,
                    itemCount: expenseCategories.length,
                    itemBuilder: (context, index) {
                      final category = expenseCategories[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Color(category.color).withOpacity(0.2),
                          child: Icon(IconData(_getIconDataCode(category.icon), fontFamily: 'MaterialIcons'), color: Color(category.color)),
                        ),
                        title: Text(category.name),
                        subtitle: Text(
                          category.budgetLimit > 0 
                            ? 'Hedef: ₺${category.budgetLimit.toStringAsFixed(0)}' 
                            : 'Hedef Belirlenmedi',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () {
                            _showSetLimitDialog(context, category);
                          },
                        ),
                        onTap: () => _showSetLimitDialog(context, category),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildBudgetStatusTab() {
    // Sadece gider kategorileri ve limiti olanlar veya harcaması olanlar
    final budgets = _categories.where((c) => c.isExpense).toList();
    
    // Harcamaları (o anki tarih filtresine göre) çekiyoruz ancak bütçe genelde aylık bakılır. 
    // Kullanıcı yıllık filtrede de bütçe görmek isterse yıllık bütçe (aylık * 12) mantığı kurulabilir 
    // ama basitlik için şu anki _categoryTotals kullanacağız.
    // _categoryTotals şu anki tarih filtrelerine göre hesaplanmış durumda.

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: budgets.length,
      itemBuilder: (context, index) {
        final category = budgets[index];
        final spent = _categoryTotals[category.id] ?? 0;
        final limit = category.budgetLimit;

        if (limit <= 0 && spent <= 0) return const SizedBox.shrink(); // İşlem veya limit yoksa gösterme

        final progress = limit > 0 ? (spent / limit) : (spent > 0 ? 1.0 : 0.0);
        
        Color progressColor;
        if (progress < 0.5) {
          progressColor = Colors.green;
        } else if (progress < 0.8) {
          progressColor = Colors.orange;
        } else {
          progressColor = Colors.red;
        }

        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(IconData(_getIconDataCode(category.icon), fontFamily: 'MaterialIcons'), color: Color(category.color)),
                    const SizedBox(width: 8),
                    Text(category.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Text(
                      limit > 0 
                        ? '%${(progress * 100).toInt()}' 
                        : 'Limit Yok',
                      style: TextStyle(fontWeight: FontWeight.bold, color: progressColor),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: limit > 0 ? (progress > 1 ? 1 : progress) : 1, // Limit yoksa full bar
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(limit > 0 ? progressColor : Colors.grey),
                    minHeight: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Harcanan: ₺${spent.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12)),
                    Text('Limit: ${limit > 0 ? '₺${limit.toStringAsFixed(0)}' : '-'}', style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSetLimitDialog(BuildContext context, Category category) {
    final TextEditingController controller = TextEditingController(
      text: category.budgetLimit > 0 ? category.budgetLimit.toStringAsFixed(0) : ''
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${category.name} Limiti'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Aylık Limit (TL)',
            border: OutlineInputBorder(),
            suffixText: 'TL',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final limit = double.tryParse(controller.text) ?? 0;
              final newCategory = Category(
                id: category.id, 
                name: category.name, 
                icon: category.icon, 
                color: category.color, 
                isExpense: category.isExpense,
                order: category.order,
                budgetLimit: limit
              );
              
              await DatabaseHelper.instance.updateCategory(newCategory);
              
              if (mounted) {
                Navigator.pop(context); // Dialog
                Navigator.pop(context); // BottomSheet (to refresh or keep open? keep open is better but logic is simpler to close)
                _loadData(); // Reload to reflect changes
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }
}
