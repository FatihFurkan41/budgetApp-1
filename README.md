# 📱 Cepp - Akıllı Öğrenci Bütçe Asistanı

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B.svg)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2.svg)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28.svg)
![SQLite](https://img.shields.io/badge/Database-SQLite-003B57.svg)

**Cepp**, öğrenciler için özel olarak tasarlanmış, modern, güvenli ve çevrimdışı öncelikli (offline-first) bir bütçe takip uygulamasıdır. Gelir-gider takibinin ötesine geçerek, bütçe hedefleri, yatırım takibi ve abonelik yönetimi ile tam finansal kontrol sağlar.

---

## ✨ Temel Özellikler

- **📊 Gelişmiş Analiz ve Raporlama:** Harcamalarınızı aylık ve yıllık grafiklerle (Pie Chart) kategorilerine göre inceleyin. Her kategorinin detaylı işlem geçmişine tek dokunuşla ulaşın.
- **🎯 Akıllı Bütçe Hedefleri:** Her kategori için aylık harcama limitleri belirleyin. Görsel ilerleme çubukları ile bütçenizin ne kadarını tükettiğinizi anlık takip edin.
- **💰 Yatırım Takibi:** Dolar (USD), Euro (EUR), Sterlin (GBP), Bitcoin (BTC), Ethereum (ETH) ve Gram Altın fiyatlarını canlı takip edin. 15 dakikalık akıllı önbellek sistemi ile veri tasarrufu sağlayın.
- **🗓️ Takvim Görünümü:** Tüm gelir ve giderlerinizi takvim üzerinde görün. Geçmişe dönük harcamalarınızı hızla kontrol edin.
- **🔔 Abonelik ve Düzenli Ödemeler:** Netflix, Spotify gibi düzenli ödemelerinizi kaydedin. Ödeme gününden önce otomatik bildirimler alın.
- **☁️ Bulut Senkronizasyon (Offline-First):** SQLite ile tamamen çevrimdışı çalışırken, internete bağlandığınızda Firebase Firestore ile verilerinizi yedekleyin. Cihaz değiştirseniz bile verileriniz güvende.
- **� Güvenli Kimlik Doğrulama:** Google Hesabı veya E-posta/Şifre ile giriş yapın. Şifre sıfırlama desteği ile hesabınızı koruyun.
- **🎨 Modern ve Dinamik Arayüz:** Material 3 tasarımı, koyu/açık mod desteği ve akıcı geçişler.

---

## 🛠️ Kullanılan Teknolojiler

- **Framework:** Flutter (Android, iOS, Windows)
- **State Management:** Riverpod
- **Yerel Veritabanı:** SQLite (`sqflite`)
- **Bulut Altyapısı (BaaS):** Firebase (Auth, Firestore)
- **Güvenli Depolama:** Flutter Secure Storage (Şifreler ve Ayarlar)
- **Grafikler:** `fl_chart`
- **Bildirimler:** `flutter_local_notifications`
---

## 🌐 API Kaynakları

Canlı fiyat verileri aşağıdaki güvenilir kaynaklardan sağlanmaktadır:

- **[Frankfurter API](https://www.frankfurter.app/):** Dolar, Euro ve Sterlin kurları için kullanılır.
- **[CoinGecko API](https://www.coingecko.com/):** Bitcoin ve Ethereum fiyatlarını takip etmek için kullanılır.
- **[Yahoo Finance](https://finance.yahoo.com/):** Altın (ONS) fiyat verisi için kullanılır.

---

## 📂 Proje Yapısı

```text
lib/
├── models/         # Veri modelleri (Transaction, Category, Investment...)
├── providers/      # Riverpod state yönetimi
├── repositories/   # Veri erişim katmanı (DB & Firestore)
├── screens/        # UI ekranları
├── services/       # İş mantığı (Sync, Price, Auth, Notification...)
└── widgets/        # Tekrar kullanılabilir UI bileşenleri
```

### 📱 Uygulama Demosu

        <style>
  .precise-crop {
    /* Değerler kenarlardan içeri ne kadar girileceğini belirtir */
    /* Üstten 10%, Sağdan 20%, Alttan 10%, Soldan 20% kırpar */
    clip-path: inset(7% 12%);
    width: 30%;
    max-width: 500px;
  }
</style>
<img src="mainmenu.gif" class="precise-crop">

---

##  Lisans

Bu proje MIT Lisansı ile lisanslanmıştır. Daha fazla bilgi için `LICENSE` dosyasına bakınız.