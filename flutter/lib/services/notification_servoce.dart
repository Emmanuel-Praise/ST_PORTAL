// // lib/services/notification_service.dart
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// class NotificationService {
//   static final NotificationService _instance = NotificationService._internal();
//   factory NotificationService() => _instance;
//   NotificationService._internal();

//   static final FlutterLocalNotificationsPlugin _notificationsPlugin =
//       FlutterLocalNotificationsPlugin();

//   Future<void> init() async {
//     const AndroidInitializationSettings initializationSettingsAndroid =
//         AndroidInitializationSettings('@mipmap/ic_launcher');
    
//     const DarwinInitializationSettings initializationSettingsIOS =
//         DarwinInitializationSettings(
//       requestAlertPermission: true,
//       requestBadgePermission: true,
//       requestSoundPermission: true,
//     );
    
//     const InitializationSettings initializationSettings =
//         InitializationSettings(
//       android: initializationSettingsAndroid,
//       iOS: initializationSettingsIOS,
//     );
    
//     await _notificationsPlugin.initialize(
//       initializationSettings,
//       onDidReceiveNotificationResponse: (details) {
//         // Handle notification tap
//         print('Notification tapped: ${details.payload}');
//       },
//     );
//   }

//   Future<void> showMessageNotification({
//     required String title,
//     required String body,
//     required String conversationId,
//     String? payload,
//   }) async {
//     const AndroidNotificationDetails androidNotificationDetails =
//         AndroidNotificationDetails(
//       'messages_channel',
//       'Messages',
//       channelDescription: 'Notifications for new messages',
//       importance: Importance.high,
//       priority: Priority.high,
//       showWhen: true,
//     );
    
//     const DarwinNotificationDetails iosNotificationDetails =
//         DarwinNotificationDetails(
//       presentAlert: true,
//       presentBadge: true,
//       presentSound: true,
//     );
    
//     const NotificationDetails notificationDetails = NotificationDetails(
//       android: androidNotificationDetails,
//       iOS: iosNotificationDetails,
//     );
    
//     await _notificationsPlugin.show(
//       0,
//       title,
//       body,
//       notificationDetails,
//       payload: payload ?? conversationId,
//     );
//   }

//   Future<void> cancelAll() async {
//     await _notificationsPlugin.cancelAll();
//   }
// }