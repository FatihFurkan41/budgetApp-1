import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/subscription.dart';
import '../services/database_helper.dart';
import '../services/notification_service.dart';

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  List<Subscription> _subscriptions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSubscriptions();
  }

  Future<void> _loadSubscriptions() async {
    setState(() => _isLoading = true);
    final subs = await DatabaseHelper.instance.getAllSubscriptions(isActive: true);
    setState(() {
      _subscriptions = subs;
      _isLoading = false;
    });
  }

  Future<void> _deleteSubscription(Subscription sub) async {
    // 1. Veritabanından sil
    await DatabaseHelper.instance.deleteSubscription(sub.id);
    
    // 2. Bildirimi İptal Et
    await NotificationService().cancelNotification(sub.id);

    // 3. Listeyi Güncelle
    _loadSubscriptions();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${sub.title} aboneliği kaldırıldı')),
      );
    }
  }

  void _confirmDelete(Subscription sub) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Aboneliği Kaldır'),
        content: Text('${sub.title} aboneliğini silmek ve hatırlatmaları kapatmak istiyor musunuz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteSubscription(sub);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aboneliklerim ve Düzenli Gelirlerim', style: TextStyle(fontSize: 18)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _subscriptions.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.subscriptions_outlined, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('Henüz aktif abonelik veya düzenli gelir yok.', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _subscriptions.length,
                  itemBuilder: (context, index) {
                    final sub = _subscriptions[index];
                    final isExpense = sub.isExpense;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isExpense ? Colors.red.shade100 : Colors.green.shade100,
                          child: Icon(
                            isExpense ? Icons.subscriptions : Icons.savings,
                            color: isExpense ? Colors.red : Colors.green,
                          ),
                        ),
                        title: Text(sub.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${_getFrequencyText(sub.frequency)} • ${DateFormat('d MMMM', 'tr').format(sub.startDate)}'),
                            if (sub.note != null && sub.note!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text('Not: ${sub.note}', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
                              ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${sub.amount.toStringAsFixed(0)} TL',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: isExpense ? Colors.red : Colors.green,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _confirmDelete(sub),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  String _getFrequencyText(int frequency) {
    switch (frequency) {
      case 0: return 'Haftalık';
      case 1: return 'Aylık';
      case 2: return 'Yıllık';
      default: return '';
    }
  }
}
