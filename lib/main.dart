import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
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
import 'services/notification_service.dart';
import 'services/theme_service.dart';
import 'services/database_helper.dart'; // DB erişimi için
import 'services/auth_service.dart'; // Auth erişimi için
import 'services/sync_service.dart'; // Sync erişimi için



void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(const AppInitializer());
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  // Başlangıç durumu: yükleniyor
  bool _initialized = false;
  // Hata durumu
  String? _error;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      // 1. Tarih formatını yükle
      await initializeDateFormatting(null, null);

      // 2. Firebase'i başlat
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // Environment variables yükle
      await dotenv.load(fileName: ".env");

      // 3. Bildirim servisini başlat
      await NotificationService().init();
      await NotificationService().scheduleSevenDayNotifications();
      
      // 4. Veritabanı Sync Listener'ı kur (Auto-Backup)
      DatabaseHelper.instance.onDatabaseChanged = () async {
         final user = AuthService().currentUser;
         if (user != null) {
           debugPrint("Veritabanı değişti, otomatik yedekleme başlatılıyor...@${DateTime.now()}");
           await SyncService().backupLocalToCloud(user.uid);
         }
      };

      // 5. Eğer kullanıcı zaten giriş yapmışsa, Real-time Listener'ı başlat
      final user = AuthService().currentUser;
      if (user != null) {
         debugPrint("Kullanıcı aktif, Real-time Sync başlatılıyor...");
         SyncService().startListeningWith(user.uid);
      }

      // 6. Temayı yükle
      final themeService = ThemeService();
      await themeService.loadTheme();

      // Her şey başarılıysa durumu güncelle
      if (mounted) {
        setState(() {
          _initialized = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
        });
      }
      debugPrint('Initialization error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Hata varsa göster
    if (_error != null) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'Uygulama başlatılırken bir sorun oluştu',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _error = null;
                        _initialize();
                      });
                    },
                    child: const Text('Tekrar Dene'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Yükleniyorsa loading ekranı göster
    if (!_initialized) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF197423)),
        ),
        home: const Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text(
                  'Uygulama Hazırlanıyor...',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Yüklendiyse ana uygulamayı başlat
    return const ButceUygulamasi();
  }
}

class ButceUygulamasi extends StatelessWidget {
  const ButceUygulamasi({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService(),
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('tr', 'TR'),
            Locale('en', 'US'),
          ],
          locale: const Locale('tr', 'TR'),
          title: 'Cepp',
          themeMode: ThemeService().themeMode,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF197423)),
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFEFF3F1),
            cardTheme: const CardThemeData(
              color: Colors.white,
              surfaceTintColor: Colors.white, // Material 3 tint fix
              elevation: 2,
            ),
            textTheme: const TextTheme(
              bodyLarge: TextStyle(color: Color(0xFF212121)),
              bodyMedium: TextStyle(color: Color(0xFF212121)),
              titleLarge: TextStyle(color: Color(0xFF212121), fontWeight: FontWeight.bold),
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
            ),
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF197423), 
              brightness: Brightness.dark,
              surface: const Color(0xFF1E2621), // Kartlar/Yüzeyler için varsayılan
            ),
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFF101412),
            cardTheme: const CardThemeData(
              color: Color(0xFF1E2621),
              surfaceTintColor: Colors.transparent, 
              elevation: 2,
            ),
            // Ikonlar için genel tema
            iconTheme: const IconThemeData(
              color: Color(0xFF81C784),
            ),
            // Metin teması
            textTheme: const TextTheme(
              bodyLarge: TextStyle(color: Color(0xFFE0E2E1)),
              bodyMedium: TextStyle(color: Color(0xFFE0E2E1)),
              titleLarge: TextStyle(color: Color(0xFFE0E2E1), fontWeight: FontWeight.bold),
              titleMedium: TextStyle(color: Color(0xFFE0E2E1)),
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              iconTheme: IconThemeData(color: Color(0xFF81C784)),
              titleTextStyle: TextStyle(color: Color(0xFFE0E2E1), fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          home: const OnboardingChecker(),
        );
      },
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
    // Bildirim izni iste
    NotificationService().requestPermissions();

    final prefs = await SharedPreferences.getInstance();
    final bool isOnboardingCompleted = prefs.getBool('onboarding_completed') ?? false;

    if (mounted) {
      setState(() {
        _showOnboarding = !isOnboardingCompleted; 
        _isLoading = false;
      });
    }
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