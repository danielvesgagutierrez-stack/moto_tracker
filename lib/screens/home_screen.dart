import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../services/widget_service.dart';
import '../utils/status_utils.dart';
import 'catalog_screen.dart';
import 'part_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  const HomeScreen({
    super.key,
    this.themeMode = ThemeMode.system,
    this.onThemeModeChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storage = StorageService();
  final _uuid = const Uuid();
  AppData? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await _storage.load();
    setState(() {
      _data = data;
      _loading = false;
    });
    await WidgetService.updateWidget(data);
    await NotificationService().init();
  }

  Future<void> _save() async {
    final data = _data;
    if (data == null) return;
    await _storage.save(data);
    await WidgetService.updateWidget(data);
    await NotificationService().showMaintenanceAlerts(data);
    setState(() {});
  }

  Future<void> _editKm() async {
    final data = _data!;
    final controller = TextEditingController(text: data.profile.currentKm.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Actualizar kilometraje'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Kilometraje actual',
            suffixText: 'km',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(controller.text.replaceAll('.', '').replaceAll(',', '').trim());
              if (v == null || v < 0) return;
              Navigator.pop(ctx, v);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (result != null) {
      data.profile.currentKm = result;
      await _save();
    }
  }

  Future<void> _editMotoName() async {
    final data = _data!;
    final controller = TextEditingController(text: data.profile.name);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nombre de la moto'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Nombre',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      data.profile.name = result;
      await _save();
    }
  }

  Future<void> _addPart() async {
    final part = MaintenancePart(
      id: _uuid.v4(),
      name: 'Nueva pieza',
      intervalType: IntervalType.km,
      intervalKm: 5000,
      warningKmBefore: 300,
      lastServiceKm: _data?.profile.currentKm ?? 0,
      lastServiceDate: DateTime.now(),
      enabled: true,
    );
    await _openPart(part, isNew: true);
  }

  Future<void> _openPart(MaintenancePart part, {bool isNew = false}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PartDetailScreen(
          part: part,
          currentKm: _data!.profile.currentKm,
          isNew: isNew,
        ),
      ),
    );
    if (changed == true) {
      if (isNew) {
        _data!.parts.add(part);
      }
      await _save();
    } else {
      // if existing, reload to discard edits (we passed the object reference)
      if (!isNew) await _load();
    }
  }

  Future<void> _deletePart(MaintenancePart part) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar pieza'),
        content: Text('¿Eliminar "${part.name}" y su historial?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      _data!.parts.removeWhere((p) => p.id == part.id);
      await _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final data = _data!;
    final now = DateTime.now();
    final overall = StatusUtils.overallHealth(data);
    final overallColor = StatusUtils.colorForHealth(overall);
    final overallPercent = (overall * 100).round().clamp(0, 100);
    final widgetPart = StatusUtils.widgetPart(data);

    final parts = [...data.parts];
    parts.sort((a, b) {
      if (a.enabled != b.enabled) return a.enabled ? -1 : 1;
      return a.health(data.profile.currentKm, now).compareTo(b.health(data.profile.currentKm, now));
    });

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onTap: _editMotoName,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data.profile.name),
              const Text('Toca el nombre para editar', style: TextStyle(fontSize: 11)),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Catálogo de motos',
            onPressed: () async {
              final selected = await Navigator.of(context).push<String>(
                MaterialPageRoute(builder: (_) => const CatalogScreen()),
              );
              if (selected != null && selected.isNotEmpty && mounted) {
                data.profile.name = selected;
                await _save();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Moto seleccionada: $selected')),
                  );
                }
              }
            },
            icon: const Icon(Icons.two_wheeler),
          ),
          IconButton(
            tooltip: widget.themeMode == ThemeMode.dark ? 'Modo claro' : 'Modo oscuro',
            onPressed: () {
              final next = widget.themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark;
              widget.onThemeModeChanged?.call(next);
            },
            icon: Icon(
              widget.themeMode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode,
            ),
          ),
          IconButton(
            tooltip: 'Permiso de notificaciones',
            onPressed: () async {
              await NotificationService().requestPermissions();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Permiso de notificaciones solicitado.')),
                );
              }
            },
            icon: const Icon(Icons.notifications_active_outlined),
          ),
          IconButton(
            tooltip: 'Actualizar widget',
            onPressed: () async {
              await WidgetService.updateWidget(data);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Widget actualizado.')),
                );
              }
            },
            icon: const Icon(Icons.widgets_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPart,
        icon: const Icon(Icons.add),
        label: const Text('Pieza'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            _HeaderCard(
              name: data.profile.name,
              km: data.profile.currentKm,
              overallPercent: overallPercent,
              overallColor: overallColor,
              widgetPartName: widgetPart?.name,
              onEditKm: _editKm,
            ),
            const SizedBox(height: 12),
            Text(
              'Piezas y mantenimientos',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'El color y la barra bajan según el uso. Toca una pieza para personalizarla o registrar un cambio.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            for (final part in parts)
              _PartCard(
                part: part,
                currentKm: data.profile.currentKm,
                now: now,
                onTap: () => _openPart(part),
                onToggle: (v) async {
                  part.enabled = v;
                  await _save();
                },
                onDelete: () => _deletePart(part),
              ),
            if (parts.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No hay piezas. Agrega una con el botón "+ Pieza".')),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final String name;
  final int km;
  final int overallPercent;
  final Color overallColor;
  final String? widgetPartName;
  final VoidCallback onEditKm;

  const _HeaderCard({
    required this.name,
    required this.km,
    required this.overallPercent,
    required this.overallColor,
    required this.widgetPartName,
    required this.onEditKm,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: overallColor.withOpacity(0.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: overallColor.withOpacity(0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _Gauge(percent: overallPercent, color: overallColor, size: 96),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Estado general', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 4),
                  Text(
                    '$overallPercent% de vida útil',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: overallColor,
                        ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: onEditKm,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.speed, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            StatusUtils.formatKm(km),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.edit, size: 16),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Widget: ${widgetPartName ?? "sin piezas activas"}',
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Gauge extends StatelessWidget {
  final int percent;
  final Color color;
  final double size;
  const _Gauge({required this.percent, required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: percent / 100.0),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => CircularProgressIndicator(
                value: value,
                strokeWidth: 10,
                backgroundColor: Colors.grey.shade300,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.two_wheeler, color: color, size: 28),
              Text('$percent%', style: TextStyle(fontWeight: FontWeight.bold, color: color)),
            ],
          ),
        ],
      ),
    );
  }
}

class _PartCard extends StatelessWidget {
  final MaintenancePart part;
  final int currentKm;
  final DateTime now;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  const _PartCard({
    required this.part,
    required this.currentKm,
    required this.now,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final health = part.health(currentKm, now);
    final percent = (health * 100).round().clamp(0, 100);
    final color = part.enabled ? StatusUtils.colorForHealth(health) : Colors.grey;
    final status = part.statusLabel(currentKm, now);
    final remaining = StatusUtils.remainingText(part, currentKm, now);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(StatusUtils.iconForPart(part.name), color: color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          part.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: part.enabled ? null : Colors.grey,
                          ),
                        ),
                        Text(
                          status,
                          style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  if (part.showOnWidget)
                    const Padding(
                      padding: EdgeInsets.only(right: 4),
                      child: Icon(Icons.widgets, size: 18, color: Colors.teal),
                    ),
                  Switch(value: part.enabled, onChanged: onToggle),
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'delete') onDelete();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: percent / 100.0),
                        duration: const Duration(milliseconds: 650),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 10,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '$percent%',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontWeight: FontWeight.bold, color: color),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                remaining,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: part.enabled ? null : Colors.grey,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

