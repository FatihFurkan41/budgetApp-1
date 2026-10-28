import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'main_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // 2 saniye sonra otomatik olarak ana ekrana geç
    _startAutoNavigation();
  }

  Future<void> _startAutoNavigation() async {
    // 2 saniye bekle
    await Future.delayed(const Duration(milliseconds: 2000));
    
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });

    // Onboarding tamamlandı olarak işaretle
    const storage = FlutterSecureStorage();
    await storage.write(key: 'onboarding_completed', value: 'true');
    
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF197423), // Tema rengi (Yeşil)
      body: SafeArea(
        child: Column(
          children: [
            // Üst boşluk
            const Spacer(),
            
            // Ortalanmış Başlık
            const Center(
              child: Text(
                'Cepp',
                style: TextStyle(
                  fontSize: 64, // Büyük ve belirgin
                  fontWeight: FontWeight.w900, // Kalın font
                  color: Colors.white,
                  letterSpacing: 2.0, // Harf aralığı
                  fontFamily: 'Roboto', // Varsa özel font
                ),
              ),
            ),
            
            const Spacer(),
            
            // Loading göstergesi
            Padding(
              padding: const EdgeInsets.all(32.0),
              child: _isLoading
                  ? const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    )
                  : const SizedBox(
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        strokeWidth: 3,
                      ),
                    ),
            ),
            
            // Alt boşluk (iOS home indicator için)
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
