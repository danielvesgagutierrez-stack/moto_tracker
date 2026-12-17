import 'package:csv/csv.dart';
import 'package:flutter/services.dart';
import '../models/catalog.dart';
import 'storage_service.dart';

/// Loads the motorcycle catalogue from a CSV asset.
///
/// Supported schemas (case-insensitive headers):
/// 1) App schema (one row per colour variant):
///    marca,modelo,ano,cilindrada,precio_cop,imagen,color,color_hex,color_imagen
/// 2) Colombia catalog schema:
///    Marca,Modelo,Cilindraje_CC,...,Precio_COP,URL_Ficha_Foto,...
class CatalogService {
  static const assetPath = 'assets/motos_colombia.csv';

  final String path;
  final StorageService storage;

  const CatalogService({
    this.path = assetPath,
    this.storage = const StorageService(),
  });

  /// Loads a CSV previously pasted by the user; falls back to the bundled
  /// catalogue asset when there is no custom CSV.
  Future<List<MotoCatalogItem>> load() async {
    final stored = await storage.loadCatalogCsv();
    final raw = (stored != null && stored.trim().isNotEmpty)
        ? stored
        : await rootBundle.loadString(path);
    return parseCsv(raw);
  }

  /// Validates and stores a CSV pasted by the user.
  Future<List<MotoCatalogItem>> saveCsv(String raw) async {
    final items = parseCsv(raw);
    if (items.isEmpty) {
      throw const FormatException(
        'El CSV no tiene modelos válidos. Revisa la cabecera y las filas.',
      );
    }
    await storage.saveCatalogCsv(raw);
    return items;
  }

  Future<void> clearCustomCsv() => storage.clearCatalogCsv();

  static List<MotoCatalogItem> parseCsv(String raw) {
    final clean = raw
        .replaceAll('\uFEFF', '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .trim();
    if (clean.isEmpty) return <MotoCatalogItem>[];

    final rows = const CsvToListConverter(
      shouldParseNumbers: false,
      eol: '\n',
    ).convert<String>(clean);
    if (rows.isEmpty) return <MotoCatalogItem>[];

    final header =
        rows.first.map((e) => e.toString().trim().toLowerCase()).toList();
    int column(List<String> names) {
      for (final name in names) {
        final i = header.indexOf(name.toLowerCase());
        if (i >= 0) return i;
      }
      return -1;
    }

    final brandIndex = column(['marca', 'brand']);
    final modelIndex = column(['modelo', 'model']);
    if (brandIndex < 0 || modelIndex < 0) return <MotoCatalogItem>[];

    final yearIndex = column(['ano', 'año', 'year']);
    final displacementIndex =
        column(['cilindrada', 'cilindraje_cc', 'cilindraje', 'cc', 'displacement']);
    final priceIndex = column(['precio_cop', 'precio', 'price', 'valor']);
    final imageIndex = column(['imagen', 'image', 'foto', 'image_url', 'imageurl']);
    final fichaIndex =
        column(['url_ficha_foto', 'url_ficha', 'ficha', 'url', 'link']);
    final colorIndex = column(['color', 'color_nombre']);
    final colorHexIndex = column(['color_hex', 'hex']);
    final colorImageIndex = column(['color_imagen', 'imagen_color']);
    final categoryIndex = column(['categoria_cilindraje', 'categoria', 'segmento']);
    final transmissionIndex = column(['transmision', 'transmisión']);

    final grouped = <String, _Accumulator>{};

    for (final row in rows.skip(1)) {
      String cell(int index) {
        if (index < 0 || index >= row.length) return '';
        return row[index].toString().trim();
      }

      final brand = cell(brandIndex);
      final model = cell(modelIndex);
      if (brand.isEmpty || model.isEmpty) continue;

      final yearText = cell(yearIndex);
      final year = int.tryParse(_digitsOnly(yearText));
      final displacement = _normalizeDisplacement(cell(displacementIndex));
      final price = _parsePrice(cell(priceIndex));
      final rawImage = _nullable(cell(imageIndex));
      final rawFicha = _nullable(cell(fichaIndex));
      final imageUrl = _looksLikeImageUrl(rawImage) ? rawImage : null;
      final detailUrl = rawFicha ?? (!_looksLikeImageUrl(rawImage) ? rawImage : null);
      final category = _nullable(cell(categoryIndex));
      final transmission = _nullable(cell(transmissionIndex));

      final key = '$brand|$model|${year ?? ''}|${displacement ?? ''}';
      final item = grouped.putIfAbsent(
        key,
        () => _Accumulator(
          brand: brand,
          model: model,
          year: year,
          displacement: displacement ?? '',
          priceCop: price,
          imageUrl: imageUrl ?? _placeholderImage(brand, model),
          detailUrl: detailUrl,
          category: category,
          transmission: transmission,
        ),
      );

      // Prefer a real image URL if a later row provides one.
      if (item.imageUrl == null && imageUrl != null) item.imageUrl = imageUrl;
      if (item.priceCop == null && price != null) item.priceCop = price;
      if (item.detailUrl == null && detailUrl != null) item.detailUrl = detailUrl;

      final colorName = cell(colorIndex);
      final colorHex = cell(colorHexIndex);
      final colorImage = _nullable(cell(colorImageIndex));
      if (colorName.isNotEmpty) {
        item.colors.add(
          MotoColor(
            name: colorName,
            hex: _normalizeHex(colorHex),
            imageUrl: _looksLikeImageUrl(colorImage) ? colorImage : null,
          ),
        );
      } else {
        // Schema without explicit color columns: try to infer a color label.
        final inferred = _inferColorName(model);
        if (inferred != null) {
          item.colors.add(
            MotoColor(
              name: inferred,
              hex: _colorHexForName(inferred),
              imageUrl: null,
            ),
          );
        }
      }
    }

    final result = grouped.values
        .map(
          (a) {
            final colors = a.colors.isEmpty
                ? [const MotoColor(name: 'Estándar', hex: '#607D8B')]
                : _dedupeColors(a.colors);
            return MotoCatalogItem(
              id: '${a.brand}|${a.model}|${a.year ?? ''}|${a.displacement}',
              brand: a.brand,
              model: a.model,
              year: a.year,
              displacement: a.displacement,
              priceCop: a.priceCop,
              imageUrl: a.imageUrl,
              detailUrl: a.detailUrl,
              category: a.category,
              transmission: a.transmission,
              colors: List.unmodifiable(colors),
            );
          },
        )
        .toList();

    result.sort((a, b) {
      final brandCompare = a.brand.toLowerCase().compareTo(b.brand.toLowerCase());
      if (brandCompare != 0) return brandCompare;
      final modelCompare = a.model.toLowerCase().compareTo(b.model.toLowerCase());
      if (modelCompare != 0) return modelCompare;
      return (a.priceCop ?? 0).compareTo(b.priceCop ?? 0);
    });
    return result;
  }

  static List<MotoColor> _dedupeColors(List<MotoColor> colors) {
    final seen = <String>{};
    final out = <MotoColor>[];
    for (final c in colors) {
      final key = '${c.name.toLowerCase()}|${c.hex.toLowerCase()}';
      if (seen.add(key)) out.add(c);
    }
    return out;
  }

  static String _digitsOnly(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');

  static double? _parsePrice(String value) {
    final cleaned = value.replaceAll(RegExp(r'[^0-9.,]'), '').replaceAll(',', '');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  static String? _nullable(String value) {
    final v = value.trim();
    if (v.isEmpty || v.toLowerCase() == 'null') return null;
    return v;
  }

  static String? _normalizeDisplacement(String value) {
    final v = value.trim();
    if (v.isEmpty) return null;
    if (RegExp(r'^\d+(\.\d+)?$').hasMatch(v)) return '${v.replaceAll(RegExp(r'\.0+$'), '')} cc';
    return v;
  }

  static bool _looksLikeImageUrl(String? value) {
    if (value == null) return false;
    final v = value.toLowerCase();
    if (!v.startsWith('http://') && !v.startsWith('https://')) return false;
    return v.contains('.jpg') ||
        v.contains('.jpeg') ||
        v.contains('.png') ||
        v.contains('.webp') ||
        v.contains('.gif') ||
        v.contains('placehold.co') ||
        v.contains('images.unsplash.com');
  }

  static String _placeholderImage(String brand, String model) {
    final text = Uri.encodeComponent('$brand $model'.trim());
    return 'https://placehold.co/800x500/1E7F4F/FFFFFF.png?text=$text';
  }

  static String _normalizeHex(String value) {
    final cleaned = value.trim().replaceFirst('#', '');
    if (cleaned.length == 6 && int.tryParse(cleaned, radix: 16) != null) {
      return '#$cleaned';
    }
    return '#757575';
  }

  static String? _inferColorName(String model) {
    final lower = model.toLowerCase();
    const known = [
      'rojo',
      'roja',
      'azul',
      'negro',
      'negra',
      'blanco',
      'blanca',
      'verde',
      'gris',
      'amarillo',
      'amarilla',
      'naranja',
      'plateado',
      'plateada',
      'dorado',
      'dorada',
      'morado',
      'morada',
      'cafe',
      'café',
      'beige',
      'mate',
    ];
    for (final color in known) {
      if (lower.contains(color)) {
        return _titleCase(color);
      }
    }
    return null;
  }

  static String _colorHexForName(String name) {
    final n = name.toLowerCase();
    if (n.contains('rojo') || n.contains('roja')) return '#D32F2F';
    if (n.contains('azul')) return '#1565C0';
    if (n.contains('negro') || n.contains('negra') || n.contains('mate')) return '#212121';
    if (n.contains('blanco') || n.contains('blanca')) return '#ECEFF1';
    if (n.contains('verde')) return '#2E7D32';
    if (n.contains('gris')) return '#757575';
    if (n.contains('amarillo') || n.contains('amarilla')) return '#F9A825';
    if (n.contains('naranja')) return '#F57C00';
    if (n.contains('plateado') || n.contains('plateada')) return '#B0BEC5';
    if (n.contains('dorado') || n.contains('dorada')) return '#C9A227';
    if (n.contains('morado') || n.contains('morada')) return '#6A1B9A';
    if (n.contains('cafe') || n.contains('café')) return '#6D4C41';
    if (n.contains('beige')) return '#D7CCC8';
    return '#607D8B';
  }

  static String _titleCase(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }
}

class _Accumulator {
  final String brand;
  final String model;
  final int? year;
  final String displacement;
  double? priceCop;
  String? imageUrl;
  String? detailUrl;
  final String? category;
  final String? transmission;
  final List<MotoColor> colors = <MotoColor>[];

  _Accumulator({
    required this.brand,
    required this.model,
    required this.year,
    required this.displacement,
    required this.priceCop,
    required this.imageUrl,
    required this.detailUrl,
    required this.category,
    required this.transmission,
  });
}
