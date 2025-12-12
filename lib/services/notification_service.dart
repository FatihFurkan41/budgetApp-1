import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'dart:io';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // Zaman dilimi verilerini yükle
    tz.initializeTimeZones();
    
    // Cihazın yerel zaman dilimini al (Opsiyonel ama önerilir)
    // final String timeZoneName = await FlutterTimezone.getLocalTimezone();
    // tz.setLocalLocation(tz.getLocation(timeZoneName));
    // Not: flutter_timezone paketi eklemedik, o yüzden şimdilik varsayılanı kullanacağız
    // veya basitçe 'Europe/Istanbul' diyebiliriz eğer hedef kitle orasıysa.
    // Ancak en doğrusu cihaz saatini kullanmaktır. Basitlik için varsayılanda bırakalım.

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
    
    // Saat 10:00 yapalım
    scheduledDate = DateTime(
      scheduledDate.year,
      scheduledDate.month,
      scheduledDate.day,
      10,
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
}
