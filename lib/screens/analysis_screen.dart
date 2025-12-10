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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analiz'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // 1. Ay/Yıl Toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                // Ay/Yıl Seçimi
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
                // Gelir/Gider Seçimi
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: _showExpense ? Colors.red[50] : Colors.green[50], // Hafif arka plan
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

          // 2. Tarih Seçici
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
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _changeDate(1),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 3. Pasta Grafik
          Expanded(
            flex: 4,
            child: _totalExpense == 0 
              ? const Center(child: Text("Bu dönemde harcama yok"))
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

          const SizedBox(height: 20),

          // 4. Kategori Listesi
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
}
