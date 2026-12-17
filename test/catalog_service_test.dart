import 'package:flutter_test/flutter_test.dart';
import 'package:moto_tracker/services/catalog_service.dart';

void main() {
  group('CatalogService.parseCsv', () {
    test('groups colour variants by brand/model/year', () {
      const csv = '''
marca,modelo,ano,cilindrada,precio_cop,imagen,color,color_hex,color_imagen
Honda,CB 190R,2026,184cc,10990000,https://img/honda.png,Rojo,#D32F2F,https://img/red.png
Honda,CB 190R,2026,184cc,10990000,https://img/honda.png,Negro,#212121,https://img/black.png
Yamaha,FZ16,2026,149cc,9490000,https://img/fz.png,Azul,#1565C0,https://img/blue.png
''';

      final items = CatalogService.parseCsv(csv);

      expect(items.length, 2);
      expect(items.first.brand, 'Honda');
      expect(items.first.colors.length, 2);
      expect(items.first.colors.first.name, 'Rojo');
      expect(items.first.colors.first.imageUrl, 'https://img/red.png');
      expect(items.last.brand, 'Yamaha');
    });

    test('returns empty list for invalid or missing required columns', () {
      expect(CatalogService.parseCsv(''), isEmpty);
      expect(CatalogService.parseCsv('foo,bar\n1,2'), isEmpty);
    });

    test('strips BOM and handles missing optional fields', () {
      const csv =
          '\uFEFFmarca,modelo,ano,cilindrada,precio_cop,imagen,color,color_hex,color_imagen\n'
          'Suzuki,DR 150,2026,149cc,7990000,,,,\n';

      final items = CatalogService.parseCsv(csv);

      expect(items.length, 1);
      expect(items.single.fullName, 'Suzuki DR 150');
      // Sin colores explícitos, la app usa un color por defecto.
      expect(items.single.colors.length, 1);
      expect(items.single.colors.single.name, 'Estándar');
      // Sin imagen real, se usa placeholder.
      expect(items.single.imageUrl, contains('placehold.co'));
    });
  });
}
