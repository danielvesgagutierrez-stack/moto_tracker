import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moto_tracker/models/catalog.dart';
import 'package:moto_tracker/screens/catalog_screen.dart';
import 'package:moto_tracker/services/catalog_service.dart';

class _FakeCatalogService extends CatalogService {
  _FakeCatalogService(this.items);

  final List<MotoCatalogItem> items;

  @override
  Future<List<MotoCatalogItem>> load() async => items;
}

void main() {
  testWidgets('catalog filters by search query', (tester) async {
    final service = _FakeCatalogService(const [
      MotoCatalogItem(
        id: '1',
        brand: 'Yamaha',
        model: 'MT-03',
        year: 2026,
        displacement: '321cc',
        priceCop: 23990000,
        colors: [MotoColor(name: 'Negro', hex: '#212121')],
      ),
      MotoCatalogItem(
        id: '2',
        brand: 'Honda',
        model: 'CB 190R',
        year: 2026,
        displacement: '184cc',
        priceCop: 10990000,
        colors: [MotoColor(name: 'Rojo', hex: '#D32F2F')],
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(home: CatalogScreen(catalogService: service)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Yamaha MT-03'), findsOneWidget);
    expect(find.text('Honda CB 190R'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'yamaha');
    await tester.pumpAndSettle();

    expect(find.text('Yamaha MT-03'), findsOneWidget);
    expect(find.text('Honda CB 190R'), findsNothing);
  });
}
