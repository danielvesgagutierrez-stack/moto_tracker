import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import '../models/models.dart';
import '../utils/status_utils.dart';

/// Handles the Android home-screen widget and launcher icon switching.
/// Icon switching is performed natively via a MethodChannel (see MainActivity.kt).
class WidgetService {
  static const _androidWidgetName = 'MotoStatusWidgetProvider';
  static const _qualifiedAndroidName = 'com.example.moto_tracker.MotoStatusWidgetProvider';
  static const _iconChannel = MethodChannel('moto_tracker/icon');

  static Future<void> updateWidget(AppData data) async {
    final part = StatusUtils.widgetPart(data);
    final overall = StatusUtils.overallHealth(data);
    final currentKm = data.profile.currentKm;
    final now = DateTime.now();

    final name = part?.name ?? 'Sin piezas activas';
    final health = part != null ? part.health(currentKm, now) : overall;
    final percent = (health * 100).round().clamp(0, 100);
    final remaining = part != null ? StatusUtils.remainingText(part, currentKm, now) : 'Activa una pieza';
    final status = part != null ? part.statusLabel(currentKm, now) : '-';
    final level = StatusUtils.levelName(health);

    await HomeWidget.saveWidgetData<String>('part_name', name);
    await HomeWidget.saveWidgetData<String>('moto_name', data.profile.name);
    await HomeWidget.saveWidgetData<String>('km', StatusUtils.formatKm(currentKm));
    await HomeWidget.saveWidgetData<int>('percent', percent);
    await HomeWidget.saveWidgetData<String>('remaining', remaining);
    await HomeWidget.saveWidgetData<String>('status', status);
    await HomeWidget.saveWidgetData<String>('level', level);

    try {
      await HomeWidget.updateWidget(
        androidName: _androidWidgetName,
        qualifiedAndroidName: _qualifiedAndroidName,
      );
    } catch (_) {
      // Widget may not be placed yet; data is still saved.
    }

    // Ask native side to switch launcher icon alias based on level.
    try {
      await _iconChannel.invokeMethod('setIconLevel', {'level': level});
    } catch (_) {
      // Best-effort: some launchers don't reflect alias changes immediately.
    }
  }
}
