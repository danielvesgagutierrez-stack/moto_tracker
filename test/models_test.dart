import 'package:flutter_test/flutter_test.dart';
import 'package:moto_tracker/models/catalog.dart';
import 'package:moto_tracker/models/models.dart';

void main() {
  group('MaintenancePart', () {
    test('health is full when just serviced', () {
      final part = MaintenancePart(
        id: 'oil',
        name: 'Aceite',
        intervalType: IntervalType.km,
        intervalKm: 3000,
        lastServiceKm: 1000,
      );
      expect(part.health(1000, DateTime(2026, 1, 1)), 1.0);
    });

    test('health decreases with kilometers', () {
      final part = MaintenancePart(
        id: 'oil',
        name: 'Aceite',
        intervalType: IntervalType.km,
        intervalKm: 3000,
        lastServiceKm: 0,
      );
      expect(part.health(1500, DateTime(2026, 1, 1)), closeTo(0.5, 0.001));
      expect(part.health(3000, DateTime(2026, 1, 1)), 0.0);
      expect(part.health(4000, DateTime(2026, 1, 1)), 0.0);
    });

    test('health uses the worst case for km and time', () {
      final part = MaintenancePart(
        id: 'oil',
        name: 'Aceite',
        intervalType: IntervalType.both,
        intervalKm: 3000,
        intervalDays: 100,
        lastServiceKm: 0,
        lastServiceDate: DateTime(2026, 1, 1),
      );
      // 10% km used, 50% time used -> time is worse.
      final health = part.health(300, DateTime(2026, 2, 20));
      expect(health, closeTo(0.5, 0.02));
    });

    test('isDue and isWarning reflect remaining life', () {
      final part = MaintenancePart(
        id: 'pads',
        name: 'Pastillas',
        intervalType: IntervalType.km,
        intervalKm: 1000,
        warningKmBefore: 200,
        lastServiceKm: 0,
      );
      final now = DateTime(2026, 1, 1);
      expect(part.isDue(1000, now), isTrue);
      expect(part.isWarning(850, now), isTrue);
      expect(part.isWarning(500, now), isFalse);
    });

    test('serializes and restores part data', () {
      final part = MaintenancePart(
        id: 'chain',
        name: 'Cadena',
        intervalType: IntervalType.time,
        intervalDays: 90,
        warningDaysBefore: 10,
        lastServiceKm: 1200,
        lastServiceDate: DateTime(2026, 1, 1),
        history: [
          ServiceRecord(
            id: 's1',
            date: DateTime(2026, 1, 1),
            kmAtService: 1200,
            cost: 50000,
            note: 'Ajuste',
          ),
        ],
      );

      final restored = MaintenancePart.fromJson(part.toJson());
      expect(restored.name, 'Cadena');
      expect(restored.intervalType, IntervalType.time);
      expect(restored.history.single.cost, 50000);
      expect(restored.history.single.note, 'Ajuste');
    });
  });

  group('MotoCatalogItem', () {
    test('matches by brand, model and displacement', () {
      const item = MotoCatalogItem(
        id: '1',
        brand: 'Yamaha',
        model: 'MT-03',
        year: 2026,
        displacement: '321cc',
      );
      expect(item.matches('yamaha'), isTrue);
      expect(item.matches('mt-03'), isTrue);
      expect(item.matches('321'), isTrue);
      expect(item.matches('honda'), isFalse);
    });

    test('formats COP price', () {
      const item = MotoCatalogItem(
        id: '1',
        brand: 'Honda',
        model: 'CB',
        priceCop: 10990000,
      );
      expect(item.priceLabel, contains('10.990.000'));
      expect(item.priceLabel, contains('COP'));
    });
  });
}
