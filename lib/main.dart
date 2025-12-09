import 'package:flutter/material.dart';
import './screens/home_screen.dart';
import 'dart:io'; // Platform kontrolü için
import 'package:sqflite_common_ffi/sqflite_ffi.dart'; // Windows/Linux için FFI girişi
import 'package:sqflite/sqflite.dart'; // sqflite paketini import edin

void main() {
  // Windows veya Linux üzerinde çalışıyorsak FFI başlatıcısını çalıştır
  if (Platform.isWindows || Platform.isLinux) {
    // FFI loader'ı başlat
    sqfliteFfiInit();
    
    // Global databaseFactory'yi FFI versiyonuna eşitle
    databaseFactory = databaseFactoryFfi;
  }

  runApp(const ButceUygulamasi());
}

class ButceUygulamasi extends StatelessWidget {
  const ButceUygulamasi({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, // Sağ üstteki "Debug" bandını kaldırır
      title: 'Öğrenci Bütçesi',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}