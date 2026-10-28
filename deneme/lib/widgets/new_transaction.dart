import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class NewTransaction extends StatefulWidget {
  final Function(String, double, DateTime, bool) addTx;

  const NewTransaction(this.addTx, {super.key});

  @override
  State<NewTransaction> createState() => _NewTransactionState();
}

class _NewTransactionState extends State<NewTransaction> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime? _selectedDate;
  bool _isExpense = true; // Varsayılan olarak "Gider" seçili olsun

  void _submitData() {
    if (_amountController.text.isEmpty) return;

    final enteredTitle = _titleController.text;
    final enteredAmount = double.parse(_amountController.text);

    // Basit doğrulama: Başlık boşsa veya tutar 0 ve altıysa veya tarih seçilmediyse işlem yapma
    if (enteredTitle.isEmpty || enteredAmount <= 0 || _selectedDate == null) {
      return;
    }

    // Veriyi ana sayfaya (Home Screen) gönder
    widget.addTx(
      enteredTitle,
      enteredAmount,
      _selectedDate!,
      _isExpense,
    );

    // Pencereyi kapat
    Navigator.of(context).pop();
  }

  void _presentDatePicker() {
    showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    ).then((pickedDate) {
      if (pickedDate == null) return;
      setState(() {
        _selectedDate = pickedDate;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 5,
      child: Container(
        padding: EdgeInsets.only(
          top: 10,
          left: 10,
          right: 10,
          // Klavye açılınca alanın kaymasını sağlar
          bottom: MediaQuery.of(context).viewInsets.bottom + 10, 
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min, // Sadece gerektiği kadar yer kapla
          children: [
            TextField(
              decoration: const InputDecoration(labelText: 'Başlık (Örn: Kahve)'),
              controller: _titleController,
              onSubmitted: (_) => _submitData(),
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Tutar (₺)'),
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onSubmitted: (_) => _submitData(),
            ),
            
            // Tarih Seçimi Satırı
            SizedBox(
              height: 70,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _selectedDate == null
                          ? 'Tarih Seçilmedi!'
                          : 'Seçilen Tarih: ${DateFormat.yMd().format(_selectedDate!)}',
                    ),
                  ),
                  TextButton(
                    onPressed: _presentDatePicker,
                    child: const Text(
                      'Tarih Seç',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),

            // Gelir / Gider Switch'i
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isExpense ? "Gider (Harcama)" : "Gelir (Para Girişi)",
                  style: TextStyle(
                    color: _isExpense ? Colors.red : Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Switch(
                  value: _isExpense,
                  activeColor: Colors.red,
                  inactiveThumbColor: Colors.green,
                  inactiveTrackColor: Colors.green.withOpacity(0.5),
                  onChanged: (val) {
                    setState(() {
                      _isExpense = val;
                    });
                  },
                ),
              ],
            ),

            const SizedBox(height: 10),
            
            ElevatedButton(
              onPressed: _submitData,
              style: ElevatedButton.styleFrom(
                 backgroundColor: Colors.blueAccent,
                 foregroundColor: Colors.white,
              ),
              child: const Text('İşlemi Ekle'),
            ),
          ],
        ),
      ),
    );
  }
}