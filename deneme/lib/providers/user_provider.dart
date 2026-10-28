import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/database_helper.dart';
import '../services/sync_service.dart';
import '../services/auth_service.dart';

final openingBalanceProvider =
    AsyncNotifierProvider<OpeningBalanceNotifier, double>(
        OpeningBalanceNotifier.new);

class OpeningBalanceNotifier extends AsyncNotifier<double> {
  final _storage = const FlutterSecureStorage();

  @override
  Future<double> build() async {
    // Listen for cloud sync updates
    final sub = DatabaseHelper.instance.syncUpdateStream.listen((_) {
      ref.invalidateSelf();
    });
    ref.onDispose(() => sub.cancel());

    final balanceStr = await _storage.read(key: 'opening_balance');
    return balanceStr != null ? double.parse(balanceStr) : 0.0;
  }

  Future<void> updateOpeningBalance(double newBalance) async {
    await _storage.write(key: 'opening_balance', value: newBalance.toString());
    
    // Invalidate state to reflect changes immediately
    ref.invalidateSelf();
    
    // Trigger cloud backup if user is logged in
    final user = AuthService().currentUser;
    if (user != null) {
      await SyncService().backupLocalToCloud(user.uid);
    }
  }
}
