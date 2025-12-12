import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart'; // kIsWeb ve debugPrint için
import 'sync_service.dart';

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
      
      // 5. Başarılı giriş sonrası otomatik yedekleme yap
      if (userCredential.user != null) {
        debugPrint("Google Sign In Başarılı. Otomatik yedekleme başlatılıyor...");
        await SyncService().backupLocalToCloud(userCredential.user!.uid);
        debugPrint("Otomatik yedekleme tamamlandı.");
      }

      return userCredential.user;
    } catch (e) {
      debugPrint("Google Sign In Hatası: $e");
      return null;
    }
  }

  // Çıkış Yap
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}
