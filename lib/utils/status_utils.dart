import 'package:flutter/material.dart';
import '../models/models.dart';

class StatusUtils {
  static Color colorForHealth(double health) {
    if (health <= 0.0) return const Color(0xFFD32F2F); // red
    if (health <= 0.25) return const Color(0xFFE64A19); // deep orange
    if (health <= 0.5) return const Color(0xFFF9A825); // amber
    if (health <= 0.75) return const Color(0xFF7CB342); // light green
    return const Color(0xFF2E7D32); // green
  }

  static String levelName(double health) {
    if (health <= 0.0) return 'critical';
    if (health <= 0.25) return 'low';
    if (health <= 0.5) return 'mid';
    if (health <= 0.75) return 'good';
    return 'full';
  }

  static IconData iconForPart(String name) {
    final n = name.toLowerCase();
    if (n.contains('aceite') || n.contains('oil')) return Icons.opacity;
    if (n.contains('freno') || n.contains('pastilla') || n.contains('brake')) {
      return Icons.disc_full;
    }
    if (n.contains('cadena') || n.contains('arrastre') || n.contains('chain')) {
      return Icons.link;
    }
    if (n.contains('llanta') || n.contains('tire')) return Icons.tire_repair;
    if (n.contains('refriger') || n.contains('coolant') || n.contains('liquid')) {
      return Icons.ac_unit;
    }
    if (n.contains('buj')) return Icons.bolt;
    if (n.contains('filtro')) return Icons.filter_alt;
    return Icons.build_circle;
  }

  static String formatKm(int km) {
    final s = km.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final posFromEnd = s.length - i;
      buf.write(s[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) buf.write('.');
    }
    return '${buf.toString()} km';
  }

  static String shortKm(int km) {
    if (km >= 1000) {
      final v = km / 1000;
      final s = v >= 10 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
      return '${s}k km';
    }
    return '$km km';
  }

  static double overallHealth(AppData data) {
    final enabled = data.parts.where((p) => p.enabled).toList();
    if (enabled.isEmpty) return 1.0;
    double minH = 1.0;
    for (final p in enabled) {
      final h = p.health(data.profile.currentKm, DateTime.now());
      if (h < minH) minH = h;
    }
    return minH;
  }

  static MaintenancePart? widgetPart(AppData data) {
    final enabled = data.parts.where((p) => p.enabled).toList();
    if (enabled.isEmpty) return null;
    final marked = enabled.where((p) => p.showOnWidget).toList();
    final list = marked.isNotEmpty ? marked : enabled;
    list.sort((a, b) => a
        .health(data.profile.currentKm, DateTime.now())
        .compareTo(b.health(data.profile.currentKm, DateTime.now())));
    return list.first;
  }

  static String remainingText(MaintenancePart part, int currentKm, DateTime now) {
    final pieces = <String>[];
    final kmRem = part.kmRemaining(currentKm);
    final dayRem = part.daysRemaining(now);
    if (kmRem != null) {
      if (kmRem <= 0) {
        pieces.add('Vencido por ${formatKm(-kmRem)}');
      } else {
        pieces.add('Faltan ${formatKm(kmRem)}');
      }
    }
    if (dayRem != null) {
      if (dayRem <= 0) {
        pieces.add('Vencido hace ${-dayRem} días');
      } else {
        pieces.add('Faltan $dayRem días');
      }
    }
    if (pieces.isEmpty) return '-';
    return pieces.join(' · ');
  }
}
