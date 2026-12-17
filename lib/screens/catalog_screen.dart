import 'package:flutter/material.dart';
import '../models/catalog.dart';
import '../services/catalog_service.dart';
import 'moto_detail_screen.dart';

/// Searchable catalogue of motorcycles available in Colombia.
class CatalogScreen extends StatefulWidget {
  final CatalogService catalogService;

  const CatalogScreen({
    super.key,
    this.catalogService = const CatalogService(),
  });

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _searchController = TextEditingController();
  List<MotoCatalogItem> _all = const [];
  String _query = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final items = await widget.catalogService.load();
      if (!mounted) return;
      setState(() {
        _all = items;
        _loading = false;
        _error = items.isEmpty ? 'El catálogo está vacío. Revisa assets/motos_colombia.csv.' : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'No se pudo leer el catálogo: $e';
      });
    }
  }

  List<MotoCatalogItem> get _filtered =>
      _all.where((item) => item.matches(_query)).toList();

  Future<void> _showImportDialog() async {
    final controller = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Importar CSV propio'),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: controller,
            maxLines: 10,
            decoration: const InputDecoration(
              labelText: 'Pega aquí tu CSV',
              hintText:
                  'marca,modelo,ano,cilindrada,precio_cop,imagen,color,color_hex,color_imagen',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Importar'),
          ),
        ],
      ),
    );

    if (result != true || !mounted) {
      controller.dispose();
      return;
    }
    final csv = controller.text;
    controller.dispose();
    try {
      final items = await widget.catalogService.saveCsv(csv);
      if (!mounted) return;
      setState(() {
        _all = items;
        _query = '';
        _searchController.clear();
        _error = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Catálogo importado: ${items.length} modelos.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo importar: $e')),
      );
    }
  }

  Future<void> _restoreBundledCatalog() async {
    try {
      await widget.catalogService.clearCustomCsv();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catálogo original restaurado.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo restaurar el catálogo.')),
      );
    }
  }

  void _openDetail(MotoCatalogItem item) async {
    final selectedName = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => MotoDetailScreen(item: item)),
    );
    if (selectedName != null && selectedName.isNotEmpty && mounted) {
      Navigator.of(context).pop(selectedName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo de motos'),
        actions: [
          IconButton(
            tooltip: 'Restaurar catálogo incluido',
            onPressed: _restoreBundledCatalog,
            icon: const Icon(Icons.restore),
          ),
          IconButton(
            tooltip: 'Importar CSV propio',
            onPressed: _showImportDialog,
            icon: const Icon(Icons.file_upload_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                labelText: 'Buscar marca, modelo o cilindrada',
                hintText: 'Ej: Yamaha, Ninja, 150cc',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '${results.length} modelo${results.length == 1 ? '' : 's'}'
              '${_query.trim().isEmpty ? '' : ' para "$_query"'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _buildBody(results),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(List<MotoCatalogItem> results) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!, textAlign: TextAlign.center),
        ),
      );
    }
    if (results.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No encontramos motos con esa búsqueda.'),
        ),
      );
    }

    return ListView.builder(
      key: ValueKey('results-${_query.length}'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final item = results[index];
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.96, end: 1),
          duration: Duration(milliseconds: 220 + (index % 5) * 30),
          curve: Curves.easeOut,
          builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
          child: _CatalogCard(item: item, onTap: () => _openDetail(item)),
        );
      },
    );
  }
}

class _CatalogCard extends StatelessWidget {
  final MotoCatalogItem item;
  final VoidCallback onTap;

  const _CatalogCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final imageUrl = item.imageUrl ?? (item.colors.isNotEmpty ? item.colors.first.imageUrl : null);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: 'moto-${item.id}',
              child: SizedBox(
                width: 112,
                height: 92,
                child: imageUrl != null
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        fadeInDuration: const Duration(milliseconds: 250),
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest,
                            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          );
                        },
                        errorBuilder: (_, __, ___) => const Icon(Icons.two_wheeler, size: 44),
                      )
                    : Container(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        child: const Icon(Icons.two_wheeler, size: 44),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.fullName,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (item.year != null) '${item.year}',
                        if (item.displacement.isNotEmpty) item.displacement,
                        '${item.colors.length} color${item.colors.length == 1 ? '' : 'es'}',
                      ].join(' · '),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.priceLabel,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
