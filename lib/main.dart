import 'package:flutter/material.dart';
import './screens/home_screen.dart';
import './screens/onboarding_screen.dart';
import './screens/main_menu_screen.dart';
import './screens/main_screen.dart'; // MainScreen Eklendi
import 'dart:io'; // Platform kontrolü için
import 'package:sqflite_common_ffi/sqflite_ffi.dart'; // Windows/Linux için FFI girişi
import 'package:sqflite/sqflite.dart'; // sqflite paketini import edin
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart'; // Tarih formatı için gerekli
import 'package:firebase_core/firebase_core.dart'; // Bunu eklemeyi unutma
import 'firebase_options.dart'; // Oluşturulan dosyayı import et


void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Async işlemler için gerekli
  
  // Türkçe tarih formatını başlat
  await initializeDateFormatting(null, null);

  // Windows veya Linux üzerinde çalışıyorsak FFI başlatıcısını çalıştır
  if (Platform.isWindows || Platform.isLinux) {
    // FFI loader'ı başlat
    sqfliteFfiInit();
    
    // Global databaseFactory'yi FFI versiyonuna eşitle
    databaseFactory = databaseFactoryFfi;
  }
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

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
      home: const OnboardingChecker(),
    );
  }
}

// Onboarding kontrolü için widget
class OnboardingChecker extends StatefulWidget {
  const OnboardingChecker({super.key});

  @override
  State<OnboardingChecker> createState() => _OnboardingCheckerState();
}

class _OnboardingCheckerState extends State<OnboardingChecker> {
  bool _isLoading = true;
  bool _showOnboarding = false;

  @override
  void initState() {
    super.initState();
    _checkOnboardingStatus();
  }

  Future<void> _checkOnboardingStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final onboardingCompleted = prefs.getBool('onboarding_completed') ?? false;
    
    setState(() {
      _showOnboarding = !onboardingCompleted;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return _showOnboarding ? const OnboardingScreen() : const MainScreen();
  }
}