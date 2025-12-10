import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main_menu_screen.dart';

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
    // 3-4 saniye sonra otomatik olarak ana ekrana geç
    _startAutoNavigation();
  }

  Future<void> _startAutoNavigation() async {
    // 3.5 saniye bekle
    await Future.delayed(const Duration(milliseconds: 3500));
    
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });

    // Onboarding tamamlandı olarak işaretle
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', true);
    
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainMenuScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF007AFF), // Mavi arka plan
      body: SafeArea(
        child: Column(
          children: [
            // Üst boşluk
            const Spacer(),
            
            // Kumbara ikonu
            Center(
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.savings,
                  size: 120,
                  color: Colors.white,
                ),
              ),
            ),
            
            const SizedBox(height: 40),
            
            // Başlık
            const Text(
              'Bütçe Takibine\nHoş Geldiniz!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Açıklama metni
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Gelir ve giderlerinizi kolayca takip edin, bütçenizi yönetin.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white.withOpacity(0.9),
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
