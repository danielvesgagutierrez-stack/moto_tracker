import 'dart:convert';

enum IntervalType { km, time, both }

class ServiceRecord {
  final String id;
  final DateTime date;
  final int kmAtService;
  final double? cost;
  final String? note;

  ServiceRecord({
    required this.id,
    required this.date,
    required this.kmAtService,
    this.cost,
    this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'kmAtService': kmAtService,
        'cost': cost,
        'note': note,
      };

  factory ServiceRecord.fromJson(Map<String, dynamic> json) => ServiceRecord(
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String),
        kmAtService: (json['kmAtService'] as num).toInt(),
        cost: json['cost'] == null ? null : (json['cost'] as num).toDouble(),
        note: json['note'] as String?,
      );
}

class MaintenancePart {
  final String id;
  String name;
  bool enabled;
  IntervalType intervalType;
  int intervalKm; // used when km/both
  int intervalDays; // used when time/both
  int warningKmBefore; // notify when remaining <= this
  int warningDaysBefore;
  int lastServiceKm;
  DateTime? lastServiceDate;
  List<ServiceRecord> history;
  bool showOnWidget;

  MaintenancePart({
    required this.id,
    required this.name,
    this.enabled = true,
    this.intervalType = IntervalType.km,
    this.intervalKm = 5000,
    this.intervalDays = 180,
    this.warningKmBefore = 300,
    this.warningDaysBefore = 15,
    this.lastServiceKm = 0,
    this.lastServiceDate,
    List<ServiceRecord>? history,
    this.showOnWidget = false,
  }) : history = history ?? [];

  MaintenancePart copy() => MaintenancePart.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'enabled': enabled,
        'intervalType': intervalType.name,
        'intervalKm': intervalKm,
        'intervalDays': intervalDays,
        'warningKmBefore': warningKmBefore,
        'warningDaysBefore': warningDaysBefore,
        'lastServiceKm': lastServiceKm,
        'lastServiceDate': lastServiceDate?.toIso8601String(),
        'history': history.map((e) => e.toJson()).toList(),
        'showOnWidget': showOnWidget,
      };

  factory MaintenancePart.fromJson(Map<String, dynamic> json) => MaintenancePart(
        id: json['id'] as String,
        name: json['name'] as String,
        enabled: json['enabled'] as bool? ?? true,
        intervalType: IntervalType.values.firstWhere(
          (e) => e.name == json['intervalType'],
          orElse: () => IntervalType.km,
        ),
        intervalKm: (json['intervalKm'] as num?)?.toInt() ?? 5000,
        intervalDays: (json['intervalDays'] as num?)?.toInt() ?? 180,
        warningKmBefore: (json['warningKmBefore'] as num?)?.toInt() ?? 300,
        warningDaysBefore: (json['warningDaysBefore'] as num?)?.toInt() ?? 15,
        lastServiceKm: (json['lastServiceKm'] as num?)?.toInt() ?? 0,
        lastServiceDate: json['lastServiceDate'] == null
            ? null
            : DateTime.parse(json['lastServiceDate'] as String),
        history: (json['history'] as List<dynamic>? ?? [])
            .map((e) => ServiceRecord.fromJson(e as Map<String, dynamic>))
            .toList(),
        showOnWidget: json['showOnWidget'] as bool? ?? false,
      );

  int kmSinceService(int currentKm) {
    final diff = currentKm - lastServiceKm;
    return diff < 0 ? 0 : diff;
  }

  int? kmRemaining(int currentKm) {
    if (intervalType == IntervalType.time) return null;
    final remaining = intervalKm - kmSinceService(currentKm);
    return remaining;
  }

  int? daysSinceService(DateTime now) {
    if (lastServiceDate == null) return null;
    return now.difference(lastServiceDate!).inDays;
  }

  int? daysRemaining(DateTime now) {
    if (intervalType == IntervalType.km) return null;
    final base = lastServiceDate ?? now;
    final due = base.add(Duration(days: intervalDays));
    return due.difference(now).inDays;
  }

  /// Returns 0.0..1.0 remaining life (1 = just serviced, 0 = due/overdue).
  double health(int currentKm, DateTime now) {
    final ratios = <double>[];
    if (intervalType == IntervalType.km || intervalType == IntervalType.both) {
      if (intervalKm <= 0) {
        ratios.add(0);
      } else {
        ratios.add((1 - (kmSinceService(currentKm) / intervalKm)).clamp(0.0, 1.0));
      }
    }
    if (intervalType == IntervalType.time || intervalType == IntervalType.both) {
      if (intervalDays <= 0) {
        ratios.add(0);
      } else {
        final base = lastServiceDate ?? now;
        final elapsed = now.difference(base).inDays;
        ratios.add((1 - (elapsed / intervalDays)).clamp(0.0, 1.0));
      }
    }
    if (ratios.isEmpty) return 1.0;
    ratios.sort();
    return ratios.first; // worst case governs
  }

  bool isDue(int currentKm, DateTime now) {
    if (!enabled) return false;
    final kmRem = kmRemaining(currentKm);
    final dayRem = daysRemaining(now);
    final kmDue = kmRem != null && kmRem <= 0;
    final dayDue = dayRem != null && dayRem <= 0;
    return kmDue || dayDue;
  }

  bool isWarning(int currentKm, DateTime now) {
    if (!enabled || isDue(currentKm, now)) return false;
    final kmRem = kmRemaining(currentKm);
    final dayRem = daysRemaining(now);
    final kmWarn = kmRem != null && kmRem <= warningKmBefore;
    final dayWarn = dayRem != null && dayRem <= warningDaysBefore;
    return kmWarn || dayWarn;
  }

  String statusLabel(int currentKm, DateTime now) {
    if (!enabled) return 'Desactivado';
    if (isDue(currentKm, now)) return 'Vencido';
    if (isWarning(currentKm, now)) return 'Próximo';
    return 'OK';
  }
}

class MotoProfile {
  String name;
  int currentKm;

  MotoProfile({required this.name, required this.currentKm});

  Map<String, dynamic> toJson() => {'name': name, 'currentKm': currentKm};

  factory MotoProfile.fromJson(Map<String, dynamic> json) => MotoProfile(
        name: json['name'] as String? ?? 'Mi moto',
        currentKm: (json['currentKm'] as num?)?.toInt() ?? 0,
      );
}

class AppData {
  MotoProfile profile;
  List<MaintenancePart> parts;

  AppData({required this.profile, required this.parts});

  Map<String, dynamic> toJson() => {
        'profile': profile.toJson(),
        'parts': parts.map((e) => e.toJson()).toList(),
      };

  factory AppData.fromJson(Map<String, dynamic> json) => AppData(
        profile: MotoProfile.fromJson(json['profile'] as Map<String, dynamic>),
        parts: (json['parts'] as List<dynamic>? ?? [])
            .map((e) => MaintenancePart.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  static AppData defaults() {
    final now = DateTime.now();
    return AppData(
      profile: MotoProfile(name: 'Mi moto', currentKm: 0),
      parts: [
        MaintenancePart(
          id: 'oil',
          name: 'Aceite de motor',
          intervalType: IntervalType.both,
          intervalKm: 3000,
          intervalDays: 180,
          warningKmBefore: 300,
          warningDaysBefore: 15,
          lastServiceKm: 0,
          lastServiceDate: now,
          showOnWidget: true,
        ),
        MaintenancePart(
          id: 'brake_pads',
          name: 'Pastillas de freno',
          intervalType: IntervalType.km,
          intervalKm: 10000,
          warningKmBefore: 800,
          lastServiceKm: 0,
          lastServiceDate: now,
        ),
        MaintenancePart(
          id: 'chain',
          name: 'Kit de arrastre / cadena',
          intervalType: IntervalType.km,
          intervalKm: 15000,
          warningKmBefore: 1000,
          lastServiceKm: 0,
          lastServiceDate: now,
        ),
        MaintenancePart(
          id: 'tires',
          name: 'Llantas',
          intervalType: IntervalType.km,
          intervalKm: 12000,
          warningKmBefore: 1000,
          lastServiceKm: 0,
          lastServiceDate: now,
        ),
        MaintenancePart(
          id: 'coolant',
          name: 'Refrigerante / líquido',
          intervalType: IntervalType.time,
          intervalDays: 365,
          warningDaysBefore: 20,
          lastServiceKm: 0,
          lastServiceDate: now,
        ),
      ],
    );
  }

  String toJsonString() => jsonEncode(toJson());
  factory AppData.fromJsonString(String s) =>
      AppData.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
