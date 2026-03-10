import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';

import 'package:flutter/material.dart' show Color; // Color kullanımı için
import 'dart:io';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // Zaman dilimi verilerini yükle
    tz.initializeTimeZones();
    
    // Cihazın yerel zaman dilimini al
    final timeZoneInfo = await FlutterTimezone.getLocalTimezone();
    final String timeZoneName = timeZoneInfo.identifier;
        
    tz.setLocalLocation(tz.getLocation(timeZoneName));

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/launcher_icon');

    
    // iOS izinleri
    final DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
      requestAlertPermission: false, // Başlangıçta izin isteme, manuel isteyeceğiz
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        // Bildirime tıklandığında yapılacaklar
      },
    );
  }

  Future<void> requestPermissions() async {
    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
              
      await androidImplementation?.requestNotificationsPermission();
      await androidImplementation?.requestExactAlarmsPermission();
    } else if (Platform.isIOS) {
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
    }
  }

  Future<void> scheduleSubscriptionNotification({
    required String id,
    required String title,
    required String body,
    required DateTime date,
  }) async {
    // Windows üzerinde bildirimlerde hata oluşabiliyor (UnimplementedError veya tekrarlı bildirim desteği yok)
    // Bu yüzden Windows'ta bildirim planlamayı atlıyoruz.
    if (Platform.isWindows) {
      // isMobile olmadığı için sessizce çık veya log bas
      return; 
    }

    // String ID'yi int ID'ye çevir (hashCode kullanılarak)
    int notificationId = id.hashCode;

    // Bildirim zamanı: Hedef tarihten 1 gün önce saat 10:00
    // Eğer tarih geçmişteyse, bir sonraki aya/yıla vs. ayarlamak gerekebilir ama 
    // şimdilik sadece gelen tarihi baz alacağız.
    
    // Tarihi, bildirim atılacak zamana çekelim (1 gün önce)
    DateTime scheduledDate = date.subtract(const Duration(days: 1));
    
    // Saat 15:00 yapalım
    scheduledDate = DateTime(
      scheduledDate.year,
      scheduledDate.month,
      scheduledDate.day,
      15,
      0,
    );

    // Eğer bu zaman şu andan eskiye düşüyorsa, bildirim atamayız/hemen atar.
    // Gelecekte bir zaman olduğundan emin olalım.
    if (scheduledDate.isBefore(DateTime.now())) {
      // Eğer 1 gün öncesi geçmişte kaldıysa, belki bugün hemen hatırlatmak ya da pas geçmek istenir.
      // Şimdilik pas geçelim veya kullanıcının seçtiği tarih ileri bir tarih olduğu varsayımıyla devam edelim.
      // Ancak döngüsel aboneliklerde mantığı burada değil, tarihi hesaplayan yerde kurmak daha doğru.
      // Biz sadece bize verilen 'date' parametresine sadık kalalım.
      return; 
    }

    await flutterLocalNotificationsPlugin.zonedSchedule(
      notificationId,
      title,
      body,
      tz.TZDateTime.from(scheduledDate, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'subscription_channel', // channel Id
          'Abonelik Hatırlatmaları', // channel Name
          channelDescription: 'Abonelik ödeme hatırlatmaları',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime, 
      // Her ay aynı gün ve saatte tekrar etmesi için dayOfMonthAndTime kullanabiliriz
      // Ancak abonelik logic'i karmaşık (yıllık, haftalık vs.) olduğu için
      // Tek seferlik kurup, her ödeme yapıldığında bir sonrakini kurmak daha güvenli olabilir.
      // Fakat Kullanıcı isteği: "Her ayın 20'si" gibi.
      // matchDateTimeComponents ile bu daha kolay.
      
      // DİKKAT: matchDateTimeComponents kullanılırsa, scheduledDate'in ay/yıl kısmı önemsizleşir,
      // gün ve saat baz alınır.
    );
  }

  Future<void> cancelNotification(String id) async {
    if (Platform.isWindows) return;
    await flutterLocalNotificationsPlugin.cancel(id.hashCode);
  }


  // --- YENİ EKLENEN KISIM: 7 Günlük Rastgele Bildirim Sistemi ---

  final List<String> _dailyMessages = [
    "Cebinde akrep mi var? Bugün bir şeyler harcadın mı? 🦂",
    "Akşam oldu, günün özetini girmeyi unutma! 🌙",
    "Kahve molası bitti mi? Harcamayı ekle hemen! ☕",
    "Bugün tasarruf günün müydü yoksa? 🤔",
    "Harcamaların kontrol altında mı? Bir bak istersen. 🧐",
    "Kuruş kuruş birikir, damlaya damlaya göl olur! 💧",
    "Bugün cüzdanına ne kadar iyi davrandın? 💸",
    "Mutfak alışverişi mi yaptın yoksa dışarıda mı yedin? Not etmeyi unutma! 🛒",
    "Algoritman şaşmasın, bütçen sarsılmasın. Verileri görelim. 📊",
    "Harcamaları girmeyince para eksilmiyor sanıyorsun ama biz görüyoruz... 👁️",
    "Cüzdanınla aran nasıl? Bugün birbirinizi üzdünüz mü? 💔",
    "Paralar nereye gidiyor? Sherlock Holmes gibi izini sürelim. 🕵️‍♂️",
    "Zengin olma yolunda ilk adım: Bu bildirime tıklayıp harcamayı girmek! 🚀",
  ];

  static const String _prefNotificationsEnabled = 'notifications_enabled';

  // Bildirimleri aç/kapa
  Future<void> toggleNotifications(bool enabled) async {
    const storage = FlutterSecureStorage();
    await storage.write(key: _prefNotificationsEnabled, value: enabled.toString());

    if (enabled) {
      await scheduleSevenDayNotifications();
    } else {
      await _cancelDailyNotifications();
    }
  }



  // Bildirim durumu açık mı?
  Future<bool> isNotificationsEnabled() async {
    const storage = FlutterSecureStorage();
    final status = await storage.read(key: _prefNotificationsEnabled);
    return status != 'false'; // Varsayılan true
  }

  // 7 günlük döngüyü kur
  Future<void> scheduleSevenDayNotifications() async {
    // Windows check
    if (Platform.isWindows) return;

    // Kullanıcı kapatmışsa kurma
    if (!await isNotificationsEnabled()) return;

    // Önce eskileri temizle (sadece bizim günlükleri)
    await _cancelDailyNotifications();

    final random = Random();
    final now = DateTime.now();

    // 7 gün boyunca (bugün dahil)
    for (int i = 0; i < 7; i++) {
      // 17:00 ile 22:00 arası rastgele saat
      final hour = 17 + random.nextInt(5); 
      final minute = random.nextInt(60);

      // Gün: Bugün + i gün
      final scheduledDateCandidate = DateTime(
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      ).add(Duration(days: i));
      
      // Eğer seçilen zaman geçmişteyse (örneğin bugün sabah 09:00 seçildi ama saat 15:00),
      // bu günü pas geçebiliriz veya yarına atabiliriz. 
      // Basitlik adına: Geçmişteyse kurma.
      if (scheduledDateCandidate.isBefore(now)) {
        continue;
      }
      
      // Rastgele mesaj seç
      final message = _dailyMessages[random.nextInt(_dailyMessages.length)];

      // ID: 100 + i (101..107)
      final id = 100 + i;

      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        'Hatırlatma',
        message,
        tz.TZDateTime.from(scheduledDateCandidate, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminders',
            'Günlük Hatırlatmalar',
            channelDescription: 'Gelir/Gider ekleme hatırlatmaları',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/launcher_icon',
            largeIcon: DrawableResourceAndroidBitmap('@mipmap/launcher_icon'),
            color: Color(0xFF197423),
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );

      // Debug log (gerekirse console'da görebilmek için)
      // print("Bildirim kuruldu: ID=$id, Saat=$scheduledDate, Mesaj=$message");
    }
  }

  Future<void> _cancelDailyNotifications() async {
    if (Platform.isWindows) return;
    // 7 gün için ayırdığımız ID'leri iptal et (0..6 veya 1..7 fark etmez, aralığı geniş tutalım)
    for (int i = 0; i <= 10; i++) {
      await flutterLocalNotificationsPlugin.cancel(100 + i);
    }
  }
}
