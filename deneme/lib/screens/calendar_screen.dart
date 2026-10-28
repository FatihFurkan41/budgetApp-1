import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction.dart';
import '../models/subscription.dart';
import 'main_menu_screen.dart';

import '../providers/transaction_provider.dart';
import '../providers/subscription_provider.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  // Hayalet işlemleri oluşturup normal işlemlerle birleştiren metod
  List<Transaction> _buildCalendarData(List<Transaction> txList, List<Subscription> subList) {
    Map<DateTime, List<Transaction>> data = {};
    
    
    // 1. Gerçek İşlemler
    for (var tx in txList) {
      final date = DateTime(tx.date.year, tx.date.month, tx.date.day);
      if (data[date] == null) data[date] = [];
      data[date]!.add(tx);
    }

    // 2. Aboneliklerden Hayalet (Ghost) İşlemler Üret
    final now = DateTime.now();
    
    for (var sub in subList) {
      DateTime nextDate = sub.startDate;
      
      // Gelecek 1.5 yıla kadar üret
      while (nextDate.year < now.year + 2) { 
        final dateKey = DateTime(nextDate.year, nextDate.month, nextDate.day);
        
        // Bu tarihte bu abonelikten gerçek bir işlem var mı?
        bool existsReal = (data[dateKey] ?? []).any((t) => t.subscriptionId == sub.id);
        
        if (!existsReal && (nextDate.isAfter(now.subtract(const Duration(days: 30))))) { 
           // Sadece gelecek ve yakın geçmiş (unutulanlar) için ghost göster
           if (data[dateKey] == null) data[dateKey] = [];
           
           data[dateKey]!.add(Transaction(
             id: 'ghost_${sub.id}_${nextDate.millisecondsSinceEpoch}',
             title: '${sub.title} (Planlanan)',
             amount: sub.amount,
             date: nextDate,
             isExpense: sub.isExpense,
             categoryId: sub.categoryId,
             subscriptionId: sub.id,
             note: 'Otomatik tekrar eden işlem',
           ));
        }

        // Tarihi ilerlet
        if (sub.frequency == 0) { // Haftalık
          nextDate = nextDate.add(const Duration(days: 7));
        } else if (sub.frequency == 1) { // Aylık
          nextDate = DateTime(nextDate.year, nextDate.month + 1, nextDate.day);
        } else if (sub.frequency == 2) { // Yıllık
          nextDate = DateTime(nextDate.year + 1, nextDate.month, nextDate.day);
        }
      }
    }

    List<Transaction> mergedList = [...txList];
    data.forEach((key, value) {
      for (var tx in value) {
        if (tx.id.startsWith('ghost_')) {
          mergedList.add(tx);
        }
      }
    });
    
    return mergedList;
  }

  List<Transaction> _getTransactionsForDay(DateTime day, List<Transaction> allTransactions) {
    return allTransactions.where((tx) {
      return isSameDay(tx.date, day);
    }).toList();
  }

  void _showDayDetails(DateTime day, List<Transaction> allTransactions) {
    final dailyTransactions = _getTransactionsForDay(day, allTransactions);
    if (dailyTransactions.isEmpty) return; // Veri yoksa açma (veya boş mesajı göster)

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          height: MediaQuery.of(context).size.height * 0.6, // Ekranın %60'ı
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Başlık ve Tarih
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat('d MMMM yyyy', 'tr').format(day),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              
              // Liste
              Expanded(
                child: ListView.builder(
                  itemCount: dailyTransactions.length,
                  itemBuilder: (context, index) {
                    final tx = dailyTransactions[index];
                    final isGhost = tx.id.startsWith('ghost_');
                    
                    return ListTile(
                      tileColor: isGhost ? Theme.of(context).colorScheme.onSurface.withOpacity(0.05) : null,
                      leading: CircleAvatar(
                        backgroundColor: (isGhost || tx.date.isAfter(DateTime.now()))
                            ? Theme.of(context).colorScheme.surface
                            : (tx.isExpense ? Colors.red[100] : Colors.green[100]),
                        child: Icon(
                          (isGhost || tx.date.isAfter(DateTime.now()))
                              ? Icons.loop 
                              : (tx.isExpense ? Icons.arrow_downward : Icons.arrow_upward),
                          color: (isGhost || tx.date.isAfter(DateTime.now()))
                              ? Theme.of(context).hintColor
                              : (tx.isExpense ? Colors.red : Colors.green),
                        ),
                      ),
                      title: Text(
                        tx.date.isAfter(DateTime.now()) && !tx.title.contains('(Planlanan)')
                            ? '${tx.title} (Planlanan)'
                            : tx.title,
                        style: TextStyle(
                          color: (isGhost || tx.date.isAfter(DateTime.now())) ? Theme.of(context).hintColor : Theme.of(context).textTheme.bodyLarge?.color,
                          decoration: isGhost ? TextDecoration.none : null, // İstersen lineThrough
                        ),
                      ),
                      subtitle: Text(tx.note ?? ''),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${tx.isExpense ? '-' : '+'}${tx.amount.toStringAsFixed(0)} ₺',
                            style: TextStyle(
                              color: (isGhost || tx.date.isAfter(DateTime.now()))
                                  ? Theme.of(context).hintColor 
                                  : (tx.isExpense ? Colors.red : Colors.green),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (isGhost || tx.date.isAfter(DateTime.now()))
                             const Icon(Icons.add_circle_outline, color: Colors.green) 
                          else
                             Icon(Icons.chevron_right, color: Colors.grey[400]),
                        ],
                      ),
                      onTap: () async {
                        Navigator.pop(context); // BottomSheet'i kapat
                        
                        if (isGhost) {
                           // Ghost'a tıklandıysa: Bunu onayla ve gerçek işlem olarak kaydet
                           // veya Düzenle ekranını aç ama "Yeni" olarak
                           // En mantıklısı: Bunu "Bugün ödendi" olarak onaylayıp kaydetmek.
                           // Basitlik için MainMenuScreen'e verileri taşıyalım ama "Yeni İşlem" gibi açsın
                           
                           final realTx = Transaction(
                             id: const Uuid().v4(), // Yeni ID
                             title: tx.title.replaceAll(' (Planlanan)', ''),
                             amount: tx.amount,
                             date: tx.date, // Planlanan tarih
                             isExpense: tx.isExpense,
                             categoryId: tx.categoryId,
                             note: tx.note,
                             subscriptionId: tx.subscriptionId,
                           );
                           
                           await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MainMenuScreen(transactionToEdit: realTx), // Edit gibi aç ama ID yeni olduğu için insert yapar mı? Hayır, kontrol lazım.
                                // MainMenuScreen logic: if widget.transactionToEdit != null -> Update.
                                // Biz "Insert" istiyoruz ama veriler dolu olsun.
                                // Bu yüzden MainMenuScreen'e "transactionToCopy" gibi bir şey eklemek veya 
                                // ID'si null olan bir transaction yollamak lazım ama modelde ID required.
                                // Çözüm: MainMenuScreen'e 'initialTransaction' parametresi eklemek.
                                // VEYA: MainMenuScreen kodunu analiz ettik, ID varsa Update yapıyor.
                                // O zaman burada direkt Insert yapıp kullanıcıya onaylatmak lazım.
                                // VEYA: Edit ekranını açalım ama kullanıcıya "Kaydet" dedirtelim.
                                // MainMenuScreen logic güncelleme gerektirebilir.
                                // Şimdilik Edit modunda açalım, ID'si var (ghost_...), MainMenu save edince update yapar.
                                // Ama biz INSERT istiyoruz.
                                
                                // Hızlı Çözüm: MainMenuScreen'e "forceInsert" parametresi eklemeye gerek yok.
                                // MainMenuState içinde "if transactionToEdit != null" update yapıyor.
                                // Eğer ID'si 'ghost_' ile başlıyorsa INSERT yap diyebiliriz MainMenu içinde.
                                // Hadi MainMenuScreen'i güncelleyelim.
                              ),
                            );
                        } else {
                          // Gerçek işlem düzenleme
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MainMenuScreen(transactionToEdit: tx),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // 1. Verileri dinle
    final transactions = ref.watch(transactionProvider).value ?? [];
    final allSubscriptions = ref.watch(subscriptionProvider).value ?? [];
    final activeSubscriptions = allSubscriptions.where((s) => s.isActive).toList();

    // 2. Takvim verisini işle
    final calendarTransactions = _buildCalendarData(transactions, activeSubscriptions);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Takvim'),
        centerTitle: true,
      ),
      body: Column(
              children: [
                TableCalendar(
                  locale: 'tr_TR',
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2030, 12, 31),
                  focusedDay: _focusedDay,
                  selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                  calendarFormat: CalendarFormat.month,
                  startingDayOfWeek: StartingDayOfWeek.monday,
                  availableCalendarFormats: const {
                    CalendarFormat.month: 'Ay',
                  },
                  
                  // Tasarım
                  calendarStyle: CalendarStyle(
                    todayDecoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    selectedDecoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                    markerDecoration: const BoxDecoration(
                      color: Colors.transparent, // Marker'ı biz çizeceğiz
                    ),
                  ),

                  // Event Loader (Hangi günlerde veri var)
                  eventLoader: (day) => _getTransactionsForDay(day, calendarTransactions),
                  
                  // Özel Marker (Gelir/Gider Yazısı)
                  calendarBuilders: CalendarBuilders(
                    markerBuilder: (context, day, events) {
                      if (events.isEmpty) return null;
                      
                      final transactions = events as List<Transaction>;
                      double income = 0;
                      double expense = 0;
                      bool hasGhost = false;

                      for (var tx in transactions) {
                        if (tx.id.startsWith('ghost_') || tx.date.isAfter(DateTime.now())) {
                          hasGhost = true;
                        }
                        if (tx.isExpense) {
                          expense += tx.amount;
                        } else {
                          income += tx.amount;
                        }
                      }

                      return Positioned(
                        bottom: 1,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hasGhost)
                               Icon(Icons.access_time, size: 8, color: Colors.green.withOpacity(0.7)),
                            if (income > 0)
                              Text(
                                '${income.toInt()}₺', 
                                style: const TextStyle(color: Colors.green, fontSize: 8, fontWeight: FontWeight.bold),
                              ),
                            if (expense > 0)
                              Text(
                                '${expense.toInt()}₺',
                                style: TextStyle(
                                  color: hasGhost ? Colors.red.withOpacity(0.6) : Colors.red, 
                                  fontSize: 8, 
                                  fontWeight: FontWeight.bold
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),

                  onDaySelected: (selectedDay, focusedDay) {
                    setState(() {
                      _selectedDay = selectedDay;
                      _focusedDay = focusedDay;
                    });
                    _showDayDetails(selectedDay, calendarTransactions);
                  },
                  
                  onPageChanged: (focusedDay) {
                    _focusedDay = focusedDay;
                  },
                ),

                const Expanded(
                  child: Center(
                    child: Text(
                      'Detayları görmek için bir güne tıklayın.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

