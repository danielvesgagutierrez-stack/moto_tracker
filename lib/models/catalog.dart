import 'package:flutter/material.dart';

/// One colour variant of a motorcycle.
///
/// In the CSV, each row represents one colour of one model. Rows that share
/// marca/modelo/año are grouped into a single [MotoCatalogItem].
class MotoColor {
  final String name;
  final String hex;
  final String? imageUrl;

  const MotoColor({
    required this.name,
    required this.hex,
    this.imageUrl,
  });

  Color get color {
    final cleaned = hex.trim().replaceFirst('#', '');
    final value = int.tryParse('FF$cleaned', radix: 16);
    return value == null ? Colors.grey : Color(value);
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'hex': hex,
        'imageUrl': imageUrl,
      };

  factory MotoColor.fromJson(Map<String, dynamic> json) => MotoColor(
        name: json['name'] as String? ?? 'Color',
        hex: json['hex'] as String? ?? '#757575',
        imageUrl: json['imageUrl'] as String?,
      );
}

/// A motorcycle available in the Colombian market catalogue.
class MotoCatalogItem {
  final String id;
  final String brand;
  final String model;
  final int? year;
  final String displacement;
  final double? priceCop;
  final String? imageUrl;
  final String? detailUrl;
  final String? category;
  final String? transmission;
  final List<MotoColor> colors;

  const MotoCatalogItem({
    required this.id,
    required this.brand,
    required this.model,
    this.year,
    this.displacement = '',
    this.priceCop,
    this.imageUrl,
    this.detailUrl,
    this.category,
    this.transmission,
    this.colors = const [],
  });

  String get fullName => '$brand $model';

  /// Case-insensitive search across brand, model, year and displacement.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return brand.toLowerCase().contains(q) ||
        model.toLowerCase().contains(q) ||
        fullName.toLowerCase().contains(q) ||
        (year?.toString() ?? '').contains(q) ||
        displacement.toLowerCase().contains(q) ||
        (category ?? '').toLowerCase().contains(q) ||
        (transmission ?? '').toLowerCase().contains(q);
  }

  String get priceLabel {
    if (priceCop == null) return 'Precio no disponible';
    final cents = (priceCop! * 100).round();
    final whole = cents ~/ 100;
    final fraction = (cents % 100).toString().padLeft(2, '0');
    final digits = whole.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final fromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (fromEnd > 1 && (fromEnd - 1) % 3 == 0) buffer.write('.');
    }
    return '\$ ${buffer.toString()},$fraction COP';
  }

  MotoCatalogItem copyWithColors(List<MotoColor> newColors) => MotoCatalogItem(
        id: id,
        brand: brand,
        model: model,
        year: year,
        displacement: displacement,
        priceCop: priceCop,
        imageUrl: imageUrl,
        detailUrl: detailUrl,
        category: category,
        transmission: transmission,
        colors: newColors,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'brand': brand,
        'model': model,
        'year': year,
        'displacement': displacement,
        'priceCop': priceCop,
        'imageUrl': imageUrl,
        'detailUrl': detailUrl,
        'category': category,
        'transmission': transmission,
        'colors': colors.map((c) => c.toJson()).toList(),
      };

  factory MotoCatalogItem.fromJson(Map<String, dynamic> json) =>
      MotoCatalogItem(
        id: json['id'] as String,
        brand: json['brand'] as String,
        model: json['model'] as String,
        year: json['year'] as int?,
        displacement: json['displacement'] as String? ?? '',
        priceCop: (json['priceCop'] as num?)?.toDouble(),
        imageUrl: json['imageUrl'] as String?,
        detailUrl: json['detailUrl'] as String?,
        category: json['category'] as String?,
        transmission: json['transmission'] as String?,
        colors: (json['colors'] as List<dynamic>? ?? [])
            .map((e) => MotoColor.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
