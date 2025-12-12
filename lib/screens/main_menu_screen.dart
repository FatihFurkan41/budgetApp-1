import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/subscription.dart';
import '../services/database_helper.dart';
import '../services/notification_service.dart';
import 'category_edit_screen.dart';

class MainMenuScreen extends StatefulWidget {
  final Transaction? transactionToEdit;

  const MainMenuScreen({
    super.key, 
    this.transactionToEdit,
  });

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  bool _isExpense = true; // Varsayılan olarak "Gider"
  DateTime _selectedDate = DateTime.now();
  
  // Güvenli tarih aralıkları tanımlıyoruz
  final DateTime _firstDate = DateTime(2020);
  final DateTime _lastDate = DateTime.now().add(const Duration(days: 365));

  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  List<Category> _categories = [];
  Category? _selectedCategory;
  bool _isLoading = true;

  // Abonelik / Tekrar durumu
  bool _isRecurring = false;
  int _recurringFrequency = 1; // 0: Haftalık, 1: Aylık, 2: Yıllık

  @override
  void initState() {
    super.initState();
    
    // Düzenleme moduysa verileri doldur
    if (widget.transactionToEdit != null) {
      final tx = widget.transactionToEdit!;
      _amountController.text = tx.amount.toString();
      _noteController.text = tx.note ?? '';
      _selectedDate = tx.date;
      _isExpense = tx.isExpense;
    }

    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    final categories = await DatabaseHelper.instance.getAllCategories(
      isExpense: _isExpense,
    );
    setState(() {
      _categories = categories;
      
      // Eğer düzenleme modundaysak ve kategori listesi yüklendiyse, doğru kategoriyi seç
      if (widget.transactionToEdit != null) {
        try {
          _selectedCategory = _categories.firstWhere(
            (cat) => cat.id == widget.transactionToEdit!.categoryId,
          );
        } catch (e) {
          // Kategori silinmiş olabilir
          _selectedCategory = null; 
        }
      } else {
        _selectedCategory = null; 
      }
      
      _isLoading = false;
    });
  }

  Future<void> _selectDate() async {
    // initialDate bounds check: selectedDate, firstDate ve lastDate arasında olmalı
    DateTime initialDate = _selectedDate;
    if (initialDate.isBefore(_firstDate)) initialDate = _firstDate;
    if (initialDate.isAfter(_lastDate)) initialDate = _lastDate;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: _firstDate,
      lastDate: _lastDate,
      locale: const Locale('tr', 'TR'),
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _selectToday() {
    setState(() {
      _selectedDate = DateTime.now();
    });
    Navigator.of(context).pop(); // Dialog'u kapat
  }

  void _showDateOptions() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.today),
                title: const Text('Bugün'),
                onTap: _selectToday,
              ),
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: const Text('Tarih Seç'),
                onTap: () {
                  Navigator.of(context).pop();
                  _selectDate();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveTransaction(BuildContext context) async {
    if (_amountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen tutar giriniz')),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Geçerli bir tutar giriniz')),
      );
      return;
    }

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen bir kategori seçiniz')),
      );
      return;
    }

    // Eğer ghost bir işlemden geldiyse, yeni bir ID oluşturuyor ve INSERT yapacağız
    bool isGhost = widget.transactionToEdit?.id.startsWith('ghost_') ?? false;
    
    final transaction = Transaction(
      id: isGhost 
          ? const Uuid().v4() // Yeni ID (Ghost -> Real)
          : (widget.transactionToEdit?.id ?? const Uuid().v4()), // Mevcut veya Yeni
      title: _selectedCategory?.name ?? (_isExpense ? 'Gider' : 'Gelir'),
      amount: amount,
      date: _selectedDate,
      isExpense: _isExpense,
      categoryId: _selectedCategory?.id,
      note: _noteController.text,
      subscriptionId: widget.transactionToEdit?.subscriptionId, // Mümkünse koru
    );

    if (widget.transactionToEdit != null && !isGhost) {
      // Güncelleme (Sadece gerçek işlemse)
      await DatabaseHelper.instance.updateTransaction(transaction);
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isExpense ? 'Gider güncellendi' : 'Gelir güncellendi'),
            backgroundColor: const Color(0xFF197423),
            behavior: SnackBarBehavior.floating, // Yüzen snackbar daha güvenli
          ),
        );
        Navigator.pop(context); // Düzenleme bitince geri dön
      }
    } else {
      // Yeni Ekleme
      
      // Eğer Abonelik ise önce Abonelik tablosuna ekle
      String? subscriptionId;
      if (_isRecurring) {
        final subId = const Uuid().v4();
        final subscription = Subscription(
          id: subId,
          title: _selectedCategory?.name ?? transaction.title,
          amount: amount,
          categoryId: _selectedCategory?.id ?? 'unknown',
          startDate: _selectedDate,
          frequency: _recurringFrequency,
          isExpense: _isExpense,
          note: _noteController.text,
          isActive: true,
        );
        await DatabaseHelper.instance.insertSubscription(subscription);
        subscriptionId = subId;
        
        // Bildirim Planla
        await NotificationService().scheduleSubscriptionNotification(
          id: subId,
          title: 'Ödeme Hatırlatması',
          body: 'Yarın ${subscription.title} (${subscription.amount} TL) ödemen var.',
          date: subscription.startDate,
        );
      }

      // İşlemi ekle (abonelik ID'si ile birlikte)
      final newTransaction = Transaction(
        id: transaction.id,
        title: transaction.title,
        amount: transaction.amount,
        date: transaction.date,
        isExpense: transaction.isExpense,
        categoryId: transaction.categoryId,
        note: transaction.note,
        subscriptionId: subscriptionId,
      );

      await DatabaseHelper.instance.insertTransaction(newTransaction);

      // Formu temizle
      _amountController.clear();
      _noteController.clear();
      // setState bu context'e bağlı olmadığı için safe
      setState(() {
        _selectedCategory = null;
        _selectedDate = DateTime.now();
        _isRecurring = false; // Reset toggle
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isExpense ? 'Gider kaydedildi' : 'Gelir kaydedildi'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold ekliyoruz çünkü bu ekran Takvimden push edildiğinde
    // parent Scaffold bulamıyor ve siyah ekran oluyor.
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // AppBar benzeri Header (Opsiyonel, zaten tasarımda yoktu sadece renk vardı)
            /* 
            Container(
              height: kToolbarHeight,
              color: Colors.blueAccent.withValues(alpha: 0.1),
              alignment: Alignment.center,
              child: const Text('Gelir/Gider', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            */
            
            Expanded( // Geri kalan alan
              child: Builder(
                builder: (context) {
                  return Column(
                children: [
                  // 1. Sabit Üst Bar (Toggle) - Scroll edilmez
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: Theme.of(context).scaffoldBackgroundColor, // Arkaplan rengi, içerik kayarken karışmasın diye
                    child: GestureDetector(
                      onHorizontalDragEnd: (details) {
                        if (details.primaryVelocity != null) {
                          if (details.primaryVelocity! > 0 && !_isExpense) {
                            setState(() {
                              _isExpense = true;
                            });
                            _loadCategories();
                          } else if (details.primaryVelocity! < 0 && _isExpense) {
                            setState(() {
                              _isExpense = false;
                            });
                            _loadCategories();
                          }
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark 
                              ? Colors.grey[800] 
                              : Colors.grey[200],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _isExpense = true;
                                  });
                                  _loadCategories();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  decoration: BoxDecoration(
                                    color: _isExpense ? const Color(0xFF197423) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'Gider',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: _isExpense ? Colors.white : const Color(0xFF197423),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _isExpense = false;
                                  });
                                  _loadCategories();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  decoration: BoxDecoration(
                                    color: !_isExpense ? const Color(0xFF197423) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'Gelir',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: !_isExpense ? Colors.white : const Color(0xFF197423),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
  
                  // 2. Scroll Edilebilir İçerik (Kalan Alan)
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8), // Üst boşluk
  
                          // Tarih Alanı
                          const Text(
                            'Tarih',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.chevron_left),
                                      onPressed: () {
                                        final prevDate = _selectedDate.subtract(const Duration(days: 1));
                                        if (prevDate.isAfter(_firstDate) || prevDate.isAtSameMomentAs(_firstDate)) {
                                           setState(() {
                                            _selectedDate = prevDate;
                                          });
                                        } else {
                                           if (_selectedDate.isAfter(_firstDate)) {
                                             setState(() {
                                               _selectedDate = _firstDate;
                                             });
                                           }
                                        }
                                      },
                                    ),
                                    Text(
                                      _isToday(_selectedDate)
                                          ? 'Bugün'
                                          : DateFormat('d MMMM yyyy', 'tr').format(_selectedDate),
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.chevron_right),
                                      onPressed: () {
                                        final nextDate = _selectedDate.add(const Duration(days: 1));
                                        if (nextDate.isBefore(_lastDate) || nextDate.isAtSameMomentAs(_lastDate)) {
                                          setState(() {
                                            _selectedDate = nextDate;
                                          });
                                        }
                                      },
                                    ),
                                  ],
                                ),
                                IconButton(
                                  icon: const Icon(Icons.calendar_today, color: Colors.blue),
                                  onPressed: _selectDate,
                                  tooltip: 'Tarih Seç',
                                ),
                              ],
                            ),
                          ),
  
                          const SizedBox(height: 24),
  
                          // Tutar Alanı
                          const Text(
                            'Tutar',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _amountController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              hintText: 'Tutarı girin',
                              suffixText: 'TL',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
  
                          const SizedBox(height: 24),
  
                          // Not Alanı
                          const Text(
                            'Not',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _noteController,
                            decoration: InputDecoration(
                              hintText: 'Not girin',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            maxLines: 3,
                          ),
  
                          const SizedBox(height: 24),
  
                          // Kategori Bölümü
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Kategori',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              TextButton.icon(
                                onPressed: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const CategoryEditScreen(),
                                    ),
                                  );
                                  _loadCategories();
                                },
                                icon: const Icon(Icons.edit, size: 18),
                                label: const Text(
                                  'Düzenle',
                                  style: TextStyle(color: Color(0xFF197423)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
  
                          // Kategori Grid
                          _isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : _categories.isEmpty
                                  ? const Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(32.0),
                                        child: Text('Henüz kategori eklenmemiş'),
                                      ),
                                    )
                                  : GridView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        childAspectRatio: 1.1,
                                      ),
                                      itemCount: _categories.length,
                                      itemBuilder: (context, index) {
                                        final category = _categories[index];
                                        final isSelected = _selectedCategory?.id == category.id;
  
                                        return GestureDetector(
                                          onTap: () {
                                            setState(() {
                                              _selectedCategory = isSelected ? null : category;
                                            });
                                          },
                                          child: Container(
                                            decoration: BoxDecoration(
                                              border: Border.all(
                                                color: isSelected ? const Color(0xFF197423) : Theme.of(context).dividerColor,
                                                width: isSelected ? 2 : 1,
                                              ),
                                              borderRadius: BorderRadius.circular(12),
                                              color: isSelected
                                                  ? const Color(0xFF197423).withOpacity(0.1)
                                                  : Theme.of(context).cardColor,
                                            ),
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  _getIconData(category.icon),
                                                  color: Color(category.color),
                                                  size: 32,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  category.name,
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: isSelected
                                                        ? FontWeight.bold
                                                        : FontWeight.normal,
                                                    color: isSelected ? const Color(0xFF197423) : Theme.of(context).textTheme.bodyMedium?.color,
                                                  ),
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
  
                          const SizedBox(height: 16),
  
                          // Tekrarla / Abonelik Switch (Sadece yeni eklemede gösterelim)
                          if (widget.transactionToEdit == null) ...[
                            SwitchListTile(
                              title: const Text('Düzenli Ödeme / Abonelik'),
                              subtitle: const Text('Otomatik olarak her dönem tekrarlanır'),
                              value: _isRecurring,
                              onChanged: (val) {
                                setState(() => _isRecurring = val);
                              },
                            ),
                            if (_isRecurring)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: DropdownButtonFormField<int>(
                                  value: _recurringFrequency,
                                  decoration: const InputDecoration(
                                    labelText: 'Sıklık',
                                    border: OutlineInputBorder(),
                                  ),
                                  items: const [
                                    DropdownMenuItem(value: 0, child: Text('Haftalık')),
                                    DropdownMenuItem(value: 1, child: Text('Aylık')),
                                    DropdownMenuItem(value: 2, child: Text('Yıllık')),
                                  ],
                                  onChanged: (val) => setState(() => _recurringFrequency = val!),
                                ),
                              ),
                          ],
  
                          const SizedBox(height: 32),
  
                          // Kaydet Butonu
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: () => _saveTransaction(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF197423),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                widget.transactionToEdit != null 
                                  ? 'Güncelle' 
                                  : (_isExpense ? 'Gideri Kaydet' : 'Geliri Kaydet'),
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
  
                          // Alt boşluk (Bottom navigation veya padding için)
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
            ), // Expanded
          ],
        ),
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'store':
      case 'local_grocery_store':
        return Icons.local_grocery_store;
      case 'restaurant':
        return Icons.restaurant;
      case 'local_cafe':
        return Icons.local_cafe;
      case 'shopping_cart':
        return Icons.shopping_cart;
      case 'local_gas_station':
        return Icons.local_gas_station;
      case 'directions_bus':
        return Icons.directions_bus;
      case 'home':
        return Icons.home;
      case 'bolt':
        return Icons.bolt;
      case 'receipt_long':
        return Icons.receipt_long;
      case 'phone_android':
        return Icons.phone_android;
      case 'sports_esports':
        return Icons.sports_esports;
      case 'subscriptions':
        return Icons.subscriptions;
      case 'checkroom':
        return Icons.checkroom;
      case 'category':
        return Icons.category;
      case 'school':
        return Icons.school;
      case 'credit_card':
        return Icons.credit_card;
      case 'more_horiz':
        return Icons.more_horiz;
      case 'directions_car':
        return Icons.directions_car;
      case 'flight':
        return Icons.flight;
      case 'local_hospital':
        return Icons.local_hospital;
      case 'fitness_center':
        return Icons.fitness_center;
      case 'movie':
        return Icons.movie;
      case 'music_note':
        return Icons.music_note;
      case 'pets':
        return Icons.pets;
      case 'child_care':
        return Icons.child_care;
      case 'work':
        return Icons.work;
      case 'account_balance':
        return Icons.account_balance;
      case 'attach_money':
        return Icons.attach_money;
      case 'savings':
        return Icons.savings;
      case 'payments':
        return Icons.payments;
      case 'wallet':
        return Icons.wallet;
      default:
        return Icons.category;
    }
  }
}
