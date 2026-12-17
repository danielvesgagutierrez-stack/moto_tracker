import 'package:flutter/material.dart';
import '../models/catalog.dart';

/// Detailed view of one catalogue model, including colour variants.
class MotoDetailScreen extends StatefulWidget {
  final MotoCatalogItem item;

  const MotoDetailScreen({super.key, required this.item});

  @override
  State<MotoDetailScreen> createState() => _MotoDetailScreenState();
}

class _MotoDetailScreenState extends State<MotoDetailScreen> {
  int _selected = 0;

  List<MotoColor> get _colors {
    if (widget.item.colors.isNotEmpty) return widget.item.colors;
    return const [
      MotoColor(name: 'Único', hex: '#757575'),
    ];
  }

  String? get _imageUrl {
    final colors = _colors;
    if (colors.isEmpty) return widget.item.imageUrl;
    final colorImage = colors[_selected].imageUrl;
    return colorImage ?? widget.item.imageUrl;
  }

  @override
  Widget build(BuildContext context) {
    final colors = _colors;
    final selectedColor = colors[_selected];
    final url = _imageUrl;

    return Scaffold(
      appBar: AppBar(title: Text(widget.item.fullName)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Hero(
            tag: 'moto-${widget.item.id}',
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              switchInCurve: Curves.easeOut,
              child: Semantics(
                label: 'Imagen de ${selectedColor.name}',
                child: ClipRRect(
                  key: ValueKey('image-$_selected-${url ?? "none"}'),
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 240,
                    width: double.infinity,
                    child: url != null
                        ? Image.network(
                            url,
                            fit: BoxFit.cover,
                            fadeInDuration: const Duration(milliseconds: 250),
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return Container(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                                child: const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            },
                            errorBuilder: (_, __, ___) => Container(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              child: const Icon(Icons.two_wheeler, size: 72),
                            ),
                          )
                        : Container(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            child: const Icon(Icons.two_wheeler, size: 72),
                          ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.item.fullName,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          Text(
            'Modelo ${widget.item.year ?? 'sin año'} · ${widget.item.displacement.isEmpty ? 'cilindrada N/D' : widget.item.displacement}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.attach_money),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.item.priceLabel,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Color', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: List.generate(colors.length, (index) {
              final color = colors[index];
              final isSelected = index == _selected;
              return GestureDetector(
                onTap: () => setState(() => _selected = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.all(isSelected ? 4 : 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: CircleAvatar(
                    backgroundColor: color.color,
                    radius: isSelected ? 22 : 18,
                    child: isSelected
                        ? Icon(
                            Icons.check,
                            color: color.color.computeLuminance() > 0.5
                                ? Colors.black87
                                : Colors.white,
                          )
                        : null,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Text(
            'Variante: ${selectedColor.name}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          Text('Ficha técnica', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _SpecRow(
            icon: Icons.calendar_today,
            label: 'Año',
            value: widget.item.year?.toString() ?? 'N/D',
          ),
          _SpecRow(
            icon: Icons.straighten,
            label: 'Cilindrada',
            value: widget.item.displacement.isEmpty
                ? 'N/D'
                : widget.item.displacement,
          ),
          _SpecRow(
            icon: Icons.palette,
            label: 'Colores',
            value: '${colors.length}',
          ),
          if (widget.item.transmission != null && widget.item.transmission!.isNotEmpty)
            _SpecRow(
              icon: Icons.settings,
              label: 'Transmisión',
              value: widget.item.transmission!,
            ),
          if (widget.item.category != null && widget.item.category!.isNotEmpty)
            _SpecRow(
              icon: Icons.category,
              label: 'Categoría',
              value: widget.item.category!,
            ),
          if (widget.item.detailUrl != null && widget.item.detailUrl!.isNotEmpty)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.link),
                title: const Text('Ficha / fuente'),
                subtitle: Text(
                  widget.item.detailUrl!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, widget.item.fullName),
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Usar como mi moto'),
          ),
          const SizedBox(height: 8),
          Text(
            'Las fotos, precios y ficha vienen del CSV. Si tu CSV trae URL de ficha (no imagen directa), la app muestra una imagen de marcador y conserva el enlace de la ficha.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SpecRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
