# 📱 Cepp - Akıllı Öğrenci Bütçe Asistanı

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B.svg)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2.svg)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28.svg)
![AI](https://img.shields.io/badge/AI-Gemini%20API-8E75B2.svg)

**Cepp**, öğrenciler için özel olarak tasarlanmış, yapay zeka destekli ve bulut tabanlı bir bütçe takip uygulamasıdır. Standart gelir-gider takibinin ötesine geçerek, sesli komut ve akıllı bildirimler ile finansal yönetimi zahmetsiz hale getirir.

---

## 📸 Ekran Görüntüleri

| Ana Sayfa (Dark) | Fiş Tarama (AI) | İstatistikler |
|:---:|:---:|:---:|
| <img src="assets/screenshots/home_dark.png" width="250"> | <img src="assets/screenshots/scan.png" width="250"> | <img src="assets/screenshots/stats.png" width="250"> |

*(Not: Buraya projenizden gerçek ekran görüntülerini eklemeyi unutmayın!)*

---

## ✨ Temel Özellikler

- **🎨 Modern Arayüz:** Material 3 tasarımı ile uyumlu, dinamik Dark/Light mod desteği.
- **☁️ Bulut Senkronizasyon:** Google ile giriş yapın, verilerinizi cihazlar arasında kaybetmeden taşıyın (Firebase Firestore).
- **🗣️ Sesli Hızlı Ekleme:** Widget üzerinden tek dokunuşla konuşarak harcama girin (Örn: "Kahveye 50 lira verdim").
- **🔔 Akıllı Bildirimler:** Sizi sıkmayan, rastgele zamanlarda gelen eğlenceli hatırlatıcılar.
- **📊 Detaylı Analiz:** Harcamalarınızı kategorilere göre grafiklerle inceleyin.

---

## 🛠️ Kullanılan Teknolojiler ve Kütüphaneler

Bu proje **Flutter** ile geliştirilmiş olup, aşağıdaki temel paketleri kullanır:

- **State Management:** `setState` & `StreamBuilder` (Reaktif UI güncellemeleri için)
- **Backend (BaaS):** - `firebase_auth`: Google Sign-In ve kimlik doğrulama.
  - `cloud_firestore`: NoSQL veritabanı ile anlık veri akışı.
- **Yapay Zeka (AI):**
  - `google_generative_ai`: Metin işleme (Gemini).
  - `speech_to_text`: Sesli komutları metne dönüştürme.
- **Diğer Araçlar:**
  - `flutter_local_notifications`: Yerel bildirim yönetimi.
  - `home_widget`: Ana ekran widget entegrasyonu.
  - `uni_links`: Deep linking (Widget'tan uygulamaya geçiş).

---

## 🚀 Kurulum ve Çalıştırma

Projeyi yerel makinenizde çalıştırmak için aşağıdaki adımları izleyin:

1. **Projeyi Klonlayın:**
   ```bash
   git clone [https://github.com/FatihFurkan41/budgetApp-1.git](https://github.com/FatihFurkan41/budgetApp-1.git)
   cd budgetApp-1