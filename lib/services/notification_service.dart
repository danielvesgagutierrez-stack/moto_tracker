import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import '../models/models.dart';
import '../utils/status_utils.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@drawable/ic_level_full');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(settings);
    tz.initializeTimeZones();
    _initialized = true;
  }

  Future<void> requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
  }

  Future<void> showMaintenanceAlerts(AppData data) async {
    await init();
    final now = DateTime.now();
    int id = 1000;
    for (final part in data.parts) {
      if (!part.enabled) continue;
      if (part.isDue(data.profile.currentKm, now)) {
        await _show(
          id++,
          'Mantenimiento vencido: ${part.name}',
          '${StatusUtils.remainingText(part, data.profile.currentKm, now)}. Toca para registrar el cambio.',
        );
      } else if (part.isWarning(data.profile.currentKm, now)) {
        await _show(
          id++,
          'Mantenimiento próximo: ${part.name}',
          StatusUtils.remainingText(part, data.profile.currentKm, now),
        );
      }
    }
  }

  Future<void> _show(int id, String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'maintenance_channel',
      'Mantenimiento de moto',
      channelDescription: 'Avisos de mantenimiento y cambios de piezas',
      importance: Importance.max,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);
    await _plugin.show(id, title, body, details);
  }

  Future<void> cancelAll() => _plugin.cancelAll();
}

