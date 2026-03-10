import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';
import '../services/notification_service.dart';
import '../services/theme_service.dart';
import '../providers/user_provider.dart';
import 'auth_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final AuthService _authService = AuthService();
  final SyncService _syncService = SyncService();
  bool _isSyncing = false;

  Future<void> _signOut() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Çıkış Yapılacak'),
        content: const Text('Hesabınızdan çıkış yapmak istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _authService.signOut();
    }
  }

  Future<void> _syncData(String uid) async {
    setState(() => _isSyncing = true);
    try {
      await _syncService.backupLocalToCloud(uid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Yedekleme başarılı! Güvendesiniz. ✅')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Yedekleme hatası: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Ayarlar'), centerTitle: true),
      body: StreamBuilder<User?>(
        initialData: _authService.currentUser,
        stream: _authService.userChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = snapshot.data;

          if (user == null) {
            // --- MİSAFİR MODU ---
            return _buildGuestView();
          } else {
            // --- GİRİŞ YAPILMIŞ MOD ---
            return _buildUserView(user);
          }
        },
      ),
    );
  }

  Widget _buildGuestView() {
    return SingleChildScrollView(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.shield_outlined, size: 80, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                'Misafir Modundasın',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Verilerin şu an sadece bu telefonda saklanıyor. Telefonunu kaybedersen verilerini de kaybedersin.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AuthScreen()),
                    );
                  },
                  icon: const Icon(Icons.login),
                  label: const Text('Giriş Yap / Kayıt Ol'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.green : Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              _buildOpeningBalanceCard(),
              _buildNotificationSettingsCard(),
              _buildThemeSettingsCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserView(User user) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundImage: user.photoURL != null
                ? NetworkImage(user.photoURL!)
                : null,
            child: user.photoURL == null
                ? const Icon(Icons.person, size: 50)
                : null,
          ),
          const SizedBox(height: 16),
          Text(
            user.displayName ?? (user.email?.split('@').first ?? 'Kullanıcı'),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Text(user.email ?? '', style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 32),

          // Yedekleme Kartı
          Card(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.green.withOpacity(0.15)
                : Colors.green.shade50,
            child: ListTile(
              leading: const Icon(Icons.cloud_upload, color: Colors.green),
              title: const Text('Verileri Buluta Yedekle'),
              subtitle: const Text('Son verilerini güvene al.'),
              trailing: _isSyncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: _isSyncing ? null : () => _syncData(user.uid),
            ),
          ),

          // Bildirim Ayarları
          _buildNotificationSettingsCard(),

          // Başlangıç Bakiyesi
          _buildOpeningBalanceCard(),

          // Tema Ayarları Kartı
          _buildThemeSettingsCard(),

          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
            label: const Text('Çıkış Yap'),
            style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeSettingsCard() {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            const ListTile(
              leading: Icon(Icons.brightness_6),
              title: Text('Görünüm Modu'),
            ),
            AnimatedBuilder(
              animation: ThemeService(),
              builder: (context, _) {
                final currentMode = ThemeService().themeMode;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildThemeOption(
                      context,
                      ThemeMode.system,
                      Icons.phone_android,
                      'Sistem',
                      currentMode,
                    ),
                    _buildThemeOption(
                      context,
                      ThemeMode.light,
                      Icons.light_mode,
                      'Açık',
                      currentMode,
                    ),
                    _buildThemeOption(
                      context,
                      ThemeMode.dark,
                      Icons.dark_mode,
                      'Koyu',
                      currentMode,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeOption(
    BuildContext context,
    ThemeMode mode,
    IconData icon,
    String label,
    ThemeMode currentMode,
  ) {
    final isSelected = mode == currentMode;
    return InkWell(
      onTap: () => ThemeService().setTheme(mode),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primaryContainer
              : null,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(color: Theme.of(context).colorScheme.primary)
              : Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Colors.grey,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationSettingsCard() {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: FutureBuilder<bool>(
        future: NotificationService().isNotificationsEnabled(),
        builder: (context, snapshot) {
          final isEnabled = snapshot.data ?? true;
          return SwitchListTile(
            title: const Text('Günlük Bildirimler'),
            subtitle: const Text('Rastgele motivasyon ve hatırlatmalar al.'),
            secondary: Icon(
              isEnabled ? Icons.notifications_active : Icons.notifications_off,
              color: isEnabled ? Colors.amber : Colors.grey,
            ),
            value: isEnabled,
            onChanged: (value) async {
              await NotificationService().toggleNotifications(value);
              setState(() {}); // UI'ı güncelle
            },
          );
        },
      ),
    );
  }

  Widget _buildOpeningBalanceCard() {
    final openingBalanceAsync = ref.watch(openingBalanceProvider);
    final balance = openingBalanceAsync.value ?? 0.0;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: const Icon(
          Icons.account_balance_wallet,
          color: Colors.blue,
        ),
        title: const Text('Başlangıç Bakiyesi'),
        subtitle: Text('₺${balance.toStringAsFixed(0)}'),
        trailing: openingBalanceAsync.isLoading 
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.edit, size: 20),
        onTap: openingBalanceAsync.isLoading ? null : () => _editOpeningBalance(balance),
      ),
    );
  }

  Future<void> _editOpeningBalance(double currentBalance) async {
    final TextEditingController amountController = TextEditingController(
      text: currentBalance > 0 ? currentBalance.toStringAsFixed(0) : '',
    );

    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Başlangıç Bakiyesi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Cüzdanınızdaki mevcut parayı buraya girin.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Tutar (₺)',
                prefixIcon: Icon(Icons.account_balance_wallet),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              final val =
                  double.tryParse(amountController.text.replaceAll(',', '.')) ??
                  0.0;
              Navigator.pop(ctx, val);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );

    if (result != null) {
      await ref.read(openingBalanceProvider.notifier).updateOpeningBalance(result);
    }
  }
}
