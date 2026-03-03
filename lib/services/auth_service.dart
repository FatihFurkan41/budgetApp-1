import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart'; // kIsWeb ve debugPrint için
import 'sync_service.dart';
import 'database_helper.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Anlık kullanıcı durumu dinleyicisi
  Stream<User?> get userChanges => _auth.authStateChanges();

  // Mevcut kullanıcı
  User? get currentUser => _auth.currentUser;

  // Google ile Giriş
  Future<User?> signInWithGoogle() async {
    try {
      // 1. Google ile oturum açma akışını başlat
       final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return null; // Kullanıcı iptal etti
      }

      // 2. Kimlik doğrulama detaylarını al
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // 3. Firebase için credential oluştur
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 4. Firebase'e giriş yap
      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      
      // 5. Başarılı giriş sonrası önce buluttan verileri çek, sonra yerel verilerle birleştirip tekrar yedekle
      if (userCredential.user != null) {
        debugPrint("Google Sign In Başarılı. Veriler geri yükleniyor...");
        try {
          // Önce buluttaki verileri indir ve yerel veritabanına ekle
          await SyncService().restoreCloudToLocal(userCredential.user!.uid);
          debugPrint("Veriler geri yüklendi.");
        } catch (e) {
          debugPrint("Veri geri yükleme hatası: $e");
        }

        debugPrint("Güncel veriler buluta yedekleniyor...");
        await SyncService().backupLocalToCloud(userCredential.user!.uid);
        debugPrint("Otomatik yedekleme tamamlandı.");
        
        // Real-time dinlemeyi başlat
        SyncService().startListeningWith(userCredential.user!.uid);
      }

      return userCredential.user;
    } catch (e) {
      debugPrint("Google Sign In Hatası: $e");
      return null;
    }
  }

  // Çıkış Yap
  Future<void> signOut() async {
    // Dinlemeyi durdur
    SyncService().stopListening();
    
    await _googleSignIn.signOut();
    await _auth.signOut();
    
    // Çıkış yapıldığında yerel veritabanını sıfırla
    await DatabaseHelper.instance.clearAllData();
  }
}
