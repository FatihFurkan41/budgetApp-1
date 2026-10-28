import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'calendar_screen.dart';
import 'analysis_screen.dart';
import 'profile_screen.dart';
import 'main_menu_screen.dart'; // Ekleme Ekranı
import 'add_investment_dialog.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0; // Başlangıçta "Cüzdan" (Home) ekranı açılsın

  // Sayfa Listesinde HomeScreen'e StatefulKey verelim ki tab indexine erişebilelim
  final GlobalKey<HomeScreenState> _homeScreenKey = GlobalKey<HomeScreenState>();

  // Sayfalar Listesi
  late final List<Widget> _pages = [
    HomeScreen(key: _homeScreenKey), // Index 0
    const CalendarScreen(),   // Index 1
    const MainMenuScreen(),   // Index 2 (FAB)
    const AnalysisScreen(),   // Index 3
    const ProfileScreen(),    // Index 4
  ];

  // HERO Butonu (Ortadaki Dev Buton)
  void _onFabPressed() {
    if (_selectedIndex == 0) {
       // Cüzdan ekranındayız, tab'i kontrol et
       final homeState = _homeScreenKey.currentState;
       if (homeState != null && homeState.isInvestmentsTabSelected) {
          // Yatırım sekmesi seçiliyse, Yatırım Ekleme dialogu göster
          showDialog(
            context: context,
            builder: (ctx) => AddInvestmentDialog(
              onInvestmentAdded: () {
                homeState.refreshData(); // Eklenen yatırımı hemen ana ekranda görmek için
              }
            )
          );
          return;
       }
    }

    // Normal Nakit / Gider ekleme menüsü
    setState(() {
      _selectedIndex = 2;
    });
  }

  // Alt Bar Navigasyon
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold body shows the selected page directly.
    // Note: Since FAB is centerDocked, Calendar is index 1, Analysis is index 2, but in our list they are 0,1,2,3.
    // We need to map visual index (0,1, 3,4) to pages index (0,1, 2,3).
    // Let's refine the logic.
    // Bottom Bar items: [Home, Calendar, (FAB), Analysis, Profile]
    
    return Scaffold(
      body: _pages[_selectedIndex],
      
      // ORTA DEV BUTON (HERO)
      floatingActionButton: SizedBox(
        height: 70, // Biraz daha büyük
        width: 70,
        child: FloatingActionButton(
          onPressed: _onFabPressed,
          elevation: 4,
          shape: const CircleBorder(), // Tam yuvarlak
          backgroundColor: const Color(0xFF197423),
          child: const Icon(Icons.add, size: 36, color: Colors.white),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      // ALT NAVİGASYON BARI
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(), // FAB için kavis
        notchMargin: 8.0, // Kavis boşluğu
        color: Theme.of(context).bottomAppBarTheme.color ?? Theme.of(context).colorScheme.surface,
        elevation: 10,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Sol Taraf (Home, Calendar)
              _buildNavItem(icon: Icons.account_balance_wallet, label: 'Cüzdan', index: 0),
              _buildNavItem(icon: Icons.calendar_today, label: 'Takvim', index: 1),

              // Orta Boşluk (FAB için)
              const SizedBox(width: 40),

              // Sağ Taraf (Analysis, Profile)
              _buildNavItem(icon: Icons.bar_chart, label: 'Analiz', index: 3),
              _buildNavItem(icon: Icons.person, label: 'Profil', index: 4),
            ],
          ),
        ),
      ),
    );
  }

  // Navigasyon Elemanı Oluşturucu
  Widget _buildNavItem({required IconData icon, required String label, required int index}) {
    final isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () => _onItemTapped(index),
      borderRadius: BorderRadius.circular(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).iconTheme.color?.withOpacity(0.6) ?? Colors.grey,
            size: 28,
          ),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6) ?? Colors.grey,
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
