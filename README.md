# CeppApp (BudgetApp)

Flutter ile geliştirilmiş; gelir-gider, abonelik ve yatırım takibi sunan kişisel bütçe ve finans yönetimi uygulaması.

## Özellikler

- **Gelir & Gider Takibi:** Kategorize edilmiş işlem ekleme, düzenleme ve filtreleme
- **Abonelik Yönetimi:** Düzenli abonelikleri takip etme ve yerel bildirimlerle hatırlatma
- **Yatırım Takibi:** Yatırım kalemlerini ve güncel değerlerini izleme
- **Analiz & Grafikler:** Pasta grafikler (l_chart) ve kategori bazlı harcama analizleri
- **Takvim Görünümü:** Tarih bazlı işlem ve ödeme takibi (	able_calendar)
- **Güvenli Depolama & Senkronizasyon:** Şifreli yerel veritabanı (sqflite_sqlcipher) ve Firebase senkronizasyonu

## Kullanılan Teknolojiler

- **Framework:** Flutter (Dart)
- **Durum Yönetimi:** Riverpod (lutter_riverpod)
- **Yerel Veritabanı:** SQLite / SQLCipher (sqflite_sqlcipher), lutter_secure_storage
- **Backend & Kimlik Doğrulama:** Firebase Auth, Google Sign-In, Cloud Firestore
- **Grafik & Takvim:** l_chart, 	able_calendar
- **Bildirimler:** lutter_local_notifications

## Kurulum

`ash
git clone https://github.com/FatihFurkan41/budgetApp-1.git
cd budgetApp-1
flutter pub get
flutter run
`

> **Not:** Firebase özelliklerinin çalışması için kendi google-services.json ve irebase_options.dart yapılandırmanızı eklemeniz gerekir.