import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/investment.dart';
import '../repositories/investment_repository.dart';

class AddInvestmentDialog extends StatefulWidget {
  final VoidCallback onInvestmentAdded;

  const AddInvestmentDialog({super.key, required this.onInvestmentAdded});

  @override
  State<AddInvestmentDialog> createState() => _AddInvestmentDialogState();
}

class _AddInvestmentDialogState extends State<AddInvestmentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _costController = TextEditingController();

  final List<Map<String, String>> _popularAssets = [
    {'name': 'Gram Altın', 'symbol': 'GA'},
    {'name': 'Çeyrek Altın', 'symbol': 'CA'},
    {'name': 'Amerikan Doları', 'symbol': 'USD'},
    {'name': 'Euro', 'symbol': 'EUR'},
    {'name': 'Bitcoin', 'symbol': 'BTC'},
    {'name': 'Ethereum', 'symbol': 'ETH'},
  ];
  
  String? _selectedSymbol;

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _costController.dispose();
    super.dispose();
  }

  void _saveInvestment() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedSymbol == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lütfen bir varlık türü seçin.')),
        );
        return;
      }

      final investment = Investment(
        id: const Uuid().v4(),
        name: _popularAssets.firstWhere((a) => a['symbol'] == _selectedSymbol!)['name']!,
        symbol: _selectedSymbol!,
        amount: double.parse(_amountController.text),
        averageCost: double.parse(_costController.text),
      );

      final repo = InvestmentRepository();
      await repo.insertInvestment(investment);
      widget.onInvestmentAdded();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yeni Varlık Ekle'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Varlık Türü'),
                value: _selectedSymbol,
                items: _popularAssets.map((asset) {
                  return DropdownMenuItem<String>(
                    value: asset['symbol'],
                    child: Text('${asset['name']} (${asset['symbol']})'),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    _selectedSymbol = val;
                  });
                },
                validator: (val) => val == null ? 'Gerekli' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Miktar (Adet / Gram)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.numbers),
                ),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Lütfen miktar girin';
                  if (double.tryParse(val) == null) return 'Geçersiz sayı';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _costController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Birim Alış Fiyatı (₺)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.attach_money),
                ),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Lütfen alış fiyatını girin';
                  if (double.tryParse(val) == null) return 'Geçersiz sayı';
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('İptal'),
        ),
        ElevatedButton(
          onPressed: _saveInvestment,
          child: const Text('Ekle'),
        ),
      ],
    );
  }
}
