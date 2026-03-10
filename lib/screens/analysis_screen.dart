import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/category.dart';
import 'category_detail_screen.dart';
import '../providers/analysis_provider.dart';
import '../providers/category_provider.dart';

class AnalysisScreen extends ConsumerStatefulWidget {
  const AnalysisScreen({super.key});

  @override
  ConsumerState<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends ConsumerState<AnalysisScreen> {

  bool _canGoForward(DateTime selectedDate, bool isMonthView) {
    final now = DateTime.now();
    if (isMonthView) {
      return selectedDate.year < now.year || 
             (selectedDate.year == now.year && selectedDate.month < now.month);
    } else {
      return selectedDate.year < now.year;
    }
  }

  @override
  Widget build(BuildContext context) {
    final analysisState = ref.watch(analysisProvider);
    final analysisController = ref.read(analysisProvider.notifier);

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
                                      _buildToggleItem('Ay', true, analysisState, analysisController),
                                      _buildToggleItem('Yıl', false, analysisState, analysisController),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: analysisState.showExpense ? Colors.red.withValues(alpha: 0.1) : Colors.green.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: analysisState.showExpense ? Colors.red.withValues(alpha: 0.3) : Colors.green.withValues(alpha: 0.3)),
                                  ),
                                  child: Row(
                                    children: [
                                      _buildTypeToggleItem('Gider', true, analysisState, analysisController),
                                      _buildTypeToggleItem('Gelir', false, analysisState, analysisController),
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
                                onPressed: () => analysisController.changeDate(-1),
                              ),
                              Text(
                                analysisState.isMonthView 
                                  ? DateFormat('MMMM yyyy', 'tr').format(analysisState.selectedDate)
                                  : DateFormat('yyyy', 'tr').format(analysisState.selectedDate),
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.chevron_right, 
                                  color: _canGoForward(analysisState.selectedDate, analysisState.isMonthView) ? null : Colors.grey,
                                ),
                                onPressed: _canGoForward(analysisState.selectedDate, analysisState.isMonthView) ? () => analysisController.changeDate(1) : null,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 10),

                        // TAB 1: Harcama Analizi
                        Expanded(
                          child: Column(
                            children: [
                              if (analysisState.expenseTotals.isEmpty && analysisState.incomeTotals.isEmpty)
                                const Expanded(child: Center(child: Text('Bu döneme ait işlem bulunmuyor.')))
                              else ...[
                      Expanded(
                        flex: 4,
                        child:  Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: PieChart(
                                PieChartData(
                                  sectionsSpace: 2,
                                  centerSpaceRadius: 40,
                                  sections: _buildPieChartSections(analysisState),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text('Toplam'),
                                  Text(
                                    '₺${(analysisState.showExpense ? analysisState.totalExpense : analysisState.totalIncome).toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 20, 
                                      fontWeight: FontWeight.bold,
                                      color: analysisState.showExpense ? Colors.red : Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                        const SizedBox(height: 10),

                        Expanded(
                          flex: 5,
                          child: ListView.separated(
                            itemCount: (analysisState.showExpense ? analysisState.expenseTotals : analysisState.incomeTotals).length,
                            separatorBuilder: (c, i) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final currentTotals = analysisState.showExpense ? analysisState.expenseTotals : analysisState.incomeTotals;
                              final catId = currentTotals.keys.elementAt(index);
                              final amount = currentTotals[catId]!;
                              final category = analysisState.categories.firstWhere(
                                (c) => c.id == catId,
                                orElse: () => Category(id: 'unknown', name: 'Bilinmeyen', icon: 'help', color: 0xFF9E9E9E, isExpense: analysisState.showExpense),
                              );
                              final totalAmount = analysisState.showExpense ? analysisState.totalExpense : analysisState.totalIncome;
                              final percentage = totalAmount > 0 ? (amount / totalAmount * 100) : 0;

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
                                  '${analysisState.showExpense ? '-' : '+'}₺${amount.toStringAsFixed(0)}',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: analysisState.showExpense ? Colors.red : Colors.green),
                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => CategoryDetailScreen(
                                        categoryId: catId,
                                        categoryName: category.name,
                                        date: analysisState.selectedDate,
                                        isMonthView: analysisState.isMonthView,
                                        isExpense: analysisState.showExpense,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                    ], // closes else ...[
                  ], // closes Column children
                ), // closes Column (Harcama Analizi)
                        ), // closes Expanded
               ], // closes Tab 1 Column children
              ), // closes Tab 1 Column
              
              // TAB 2: Bütçe Durumu
              _buildBudgetStatusTab(analysisState),
            ], // closes TabBarView children
          ), // closes TabBarView
        ), // closes Expanded
      ], // closes main Column children
    ), // closes main Column
  ), // closes DefaultTabController
); // closes Scaffold
  }

  Widget _buildToggleItem(String text, bool isMonth, AnalysisState state, AnalysisController controller) {
    final isSelected = state.isMonthView == isMonth;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          controller.toggleMonthView(isMonth);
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
              color: isSelected ? Colors.blue : Theme.of(context).hintColor,
            ),
          ),
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildPieChartSections(AnalysisState state) {
    List<PieChartSectionData> sections = [];
    final currentTotals = state.showExpense ? state.expenseTotals : state.incomeTotals;
    final totalAmount = state.showExpense ? state.totalExpense : state.totalIncome;

    if (totalAmount == 0) return sections;

    currentTotals.forEach((catId, amount) {
      final category = state.categories.firstWhere(
        (c) => c.id == catId,
        orElse: () => Category(id: 'unknown', name: 'Bilinmeyen', icon: 'help', color: 0xFF9E9E9E, isExpense: state.showExpense),
      );
      
      final percentage = (amount / totalAmount) * 100;

      sections.add(PieChartSectionData(
        color: Color(category.color),
        value: amount,
        title: '${percentage.toInt()}%',
        radius: 50,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ));
    });

    return sections;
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
  Widget _buildTypeToggleItem(String text, bool isExpense, AnalysisState state, AnalysisController controller) {
    final isSelected = state.showExpense == isExpense;
    Color activeColor = isExpense ? Colors.red : Colors.green;
    
    return Expanded(
      child: GestureDetector(
        onTap: () {
          controller.toggleExpenseView(isExpense);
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
              color: isSelected ? Colors.white : Theme.of(context).hintColor,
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
        // Read directly from provider to get latest generic states without relying on local var
        final analysisState = ref.read(analysisProvider);
        // Only show expense categories for budgeting
        final expenseCategories = analysisState.categories.where((c) => c.isExpense).toList();
        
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
                      // Limit 0 veya daha küçükse "Limit Yok" kabul edilir
                      final hasLimit = category.budgetLimit > 0;
                      
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Color(category.color).withValues(alpha: 0.2),
                          child: Icon(IconData(_getIconDataCode(category.icon), fontFamily: 'MaterialIcons'), color: Color(category.color)),
                        ),
                        title: Text(category.name),
                        subtitle: Text(
                          hasLimit
                            ? 'Hedef: ₺${category.budgetLimit.toStringAsFixed(0)}' 
                            : 'Limit Yok',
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

  Widget _buildBudgetStatusTab(AnalysisState state) {
    // Sadece gider kategorileri ve limiti olanlar veya harcaması olanlar
    final budgets = state.categories.where((c) => c.isExpense).toList();
    
    // Harcamaları (o anki tarih filtresine göre) çekiyoruz ancak bütçe genelde aylık bakılır. 
    // Kullanıcı yıllık filtrede de bütçe görmek isterse yıllık bütçe (aylık * 12) mantığı kurulabilir 
    // ama basitlik için şu anki _categoryTotals kullanacağız.
    // _categoryTotals şu anki tarih filtrelerine göre hesaplanmış durumda.

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: budgets.length,
      itemBuilder: (context, index) {
        final category = budgets[index];
        final spent = state.expenseTotals[category.id] ?? 0;
        final limit = category.budgetLimit;
        final hasLimit = limit > 0;

        // İşlem yoksa ve limit belirlenmemişse gösterme
        if (!hasLimit && spent <= 0) return const SizedBox.shrink(); 

        double progress = 0.0;
        if (hasLimit) {
           progress = spent / limit;
        } else {
           progress = 0.0;
        }
        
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
                      hasLimit ? '%${(progress * 100).toInt()}' : 'Limit Yok',
                      style: TextStyle(fontWeight: FontWeight.bold, color: hasLimit ? progressColor : Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: hasLimit ? (progress > 1 ? 1 : progress) : 1, // Limit yoksa full bar
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(hasLimit ? progressColor : Colors.grey),
                    minHeight: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Harcanan: ₺${spent.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12)),
                    Text('Limit: ${hasLimit ? '₺${limit.toStringAsFixed(0)}' : '-'}', style: const TextStyle(fontSize: 12)),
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
    // Ekranda göstereceğimiz text: eğer limit yok (-1) ise boş, varsa o değer çıksın
    final TextEditingController controller = TextEditingController(
      text: category.budgetLimit > 0 ? category.budgetLimit.toStringAsFixed(0) : ''
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${category.name} Limiti'),
        // İçeriği biraz bilgilendirici yapalım
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Limiti kaldırmak için alanı boş bırakın veya 0 yazın.",
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Aylık Limit (TL)',
                border: OutlineInputBorder(),
                suffixText: 'TL',
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Eğer alan boş bırakıldıysa veya 0 ise bütçe limiti yok kabul edilir (0.0)
              final limit = (controller.text.trim().isEmpty || controller.text.trim() == "0")
                  ? 0.0 
                  : double.tryParse(controller.text) ?? 0.0;
                  
              final newCategory = Category(
                id: category.id, 
                name: category.name, 
                icon: category.icon, 
                color: category.color, 
                isExpense: category.isExpense,
                order: category.order,
                budgetLimit: limit
              );
              
              await ref.read(categoryProvider.notifier).updateCategory(newCategory);
              
              if (context.mounted) {
                Navigator.pop(context); // Dialog
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }
}

