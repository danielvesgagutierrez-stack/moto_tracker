import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../utils/status_utils.dart';

class PartDetailScreen extends StatefulWidget {
  final MaintenancePart part;
  final int currentKm;
  final bool isNew;

  const PartDetailScreen({
    super.key,
    required this.part,
    required this.currentKm,
    this.isNew = false,
  });

  @override
  State<PartDetailScreen> createState() => _PartDetailScreenState();
}

class _PartDetailScreenState extends State<PartDetailScreen> {
  late TextEditingController _name;
  late TextEditingController _intervalKm;
  late TextEditingController _intervalDays;
  late TextEditingController _warnKm;
  late TextEditingController _warnDays;
  late TextEditingController _lastServiceKm;
  late bool _enabled;
  late IntervalType _intervalType;
  late bool _showOnWidget;
  DateTime? _lastServiceDate;
  final _fmt = DateFormat('dd/MM/yyyy');
  final _money = NumberFormat.currency(locale: 'es_CO', symbol: r'$', decimalDigits: 0);

  MaintenancePart get p => widget.part;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: p.name);
    _intervalKm = TextEditingController(text: p.intervalKm.toString());
    _intervalDays = TextEditingController(text: p.intervalDays.toString());
    _warnKm = TextEditingController(text: p.warningKmBefore.toString());
    _warnDays = TextEditingController(text: p.warningDaysBefore.toString());
    _lastServiceKm = TextEditingController(text: p.lastServiceKm.toString());
    _enabled = p.enabled;
    _intervalType = p.intervalType;
    _showOnWidget = p.showOnWidget;
    _lastServiceDate = p.lastServiceDate;
  }

  @override
  void dispose() {
    _name.dispose();
    _intervalKm.dispose();
    _intervalDays.dispose();
    _warnKm.dispose();
    _warnDays.dispose();
    _lastServiceKm.dispose();
    super.dispose();
  }

  int _parseInt(TextEditingController c, int fallback) {
    final v = int.tryParse(c.text.replaceAll('.', '').replaceAll(',', '').trim());
    return v ?? fallback;
  }

  void _applyToModel() {
    p.name = _name.text.trim().isEmpty ? 'Pieza' : _name.text.trim();
    p.enabled = _enabled;
    p.intervalType = _intervalType;
    p.intervalKm = _parseInt(_intervalKm, p.intervalKm);
    p.intervalDays = _parseInt(_intervalDays, p.intervalDays);
    p.warningKmBefore = _parseInt(_warnKm, p.warningKmBefore);
    p.warningDaysBefore = _parseInt(_warnDays, p.warningDaysBefore);
    p.lastServiceKm = _parseInt(_lastServiceKm, p.lastServiceKm);
    p.lastServiceDate = _lastServiceDate;
    p.showOnWidget = _showOnWidget;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastServiceDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Fecha del último cambio',
    );
    if (picked != null) setState(() => _lastServiceDate = picked);
  }

  Future<void> _registerService() async {
    final kmCtrl = TextEditingController(text: widget.currentKm.toString());
    final costCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime date = DateTime.now();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Registrar cambio / servicio'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: kmCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Kilometraje al momento del cambio',
                    suffixText: 'km',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: costCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Precio (opcional)',
                    hintText: 'Ej: 45000',
                    prefixText: r'$ ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nota (opcional)',
                    hintText: 'Marca, taller, etc.',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: Text('Fecha: ${_fmt.format(date)}')),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: date,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) setLocal(() => date = picked);
                      },
                      child: const Text('Cambiar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
          ],
        ),
      ),
    );

    if (ok == true) {
      final km = int.tryParse(kmCtrl.text.replaceAll('.', '').replaceAll(',', '').trim()) ?? widget.currentKm;
      final cost = double.tryParse(costCtrl.text.replaceAll('.', '').replaceAll(',', '.').trim());
      final note = noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim();
      final record = ServiceRecord(
        id: const Uuid().v4(),
        date: date,
        kmAtService: km,
        cost: cost,
        note: note,
      );
      setState(() {
        p.history.insert(0, record);
        p.lastServiceKm = km;
        p.lastServiceDate = date;
        _lastServiceKm.text = km.toString();
        _lastServiceDate = date;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Servicio registrado. Recuerda guardar los cambios.')),
      );
    }
  }

  Future<void> _deleteRecord(ServiceRecord r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar registro'),
        content: const Text('¿Eliminar este registro del historial?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (ok == true) {
      setState(() => p.history.removeWhere((e) => e.id == r.id));
    }
  }

  void _save() {
    _applyToModel();
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    // Use a preview of health based on current field values.
    final previewPart = p.copy();
    previewPart.enabled = _enabled;
    previewPart.intervalType = _intervalType;
    previewPart.intervalKm = _parseInt(_intervalKm, previewPart.intervalKm);
    previewPart.intervalDays = _parseInt(_intervalDays, previewPart.intervalDays);
    previewPart.warningKmBefore = _parseInt(_warnKm, previewPart.warningKmBefore);
    previewPart.warningDaysBefore = _parseInt(_warnDays, previewPart.warningDaysBefore);
    previewPart.lastServiceKm = _parseInt(_lastServiceKm, previewPart.lastServiceKm);
    previewPart.lastServiceDate = _lastServiceDate;
    final health = previewPart.health(widget.currentKm, DateTime.now());
    final percent = (health * 100).round().clamp(0, 100);
    final color = _enabled ? StatusUtils.colorForHealth(health) : Colors.grey;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew ? 'Nueva pieza' : 'Detalle de pieza'),
        actions: [
          TextButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('Guardar'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _StatusPreview(
            percent: percent,
            color: color,
            label: StatusUtils.remainingText(previewPart, widget.currentKm, DateTime.now()),
            name: _name.text.isEmpty ? p.name : _name.text,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Nombre de la pieza / mantenimiento',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.build),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Activar seguimiento'),
            subtitle: const Text('Si está desactivado, no cuenta para alertas ni estado general'),
            value: _enabled,
            onChanged: (v) => setState(() => _enabled = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Mostrar esta pieza en el widget'),
            subtitle: const Text('Si varias están marcadas, el widget muestra la más urgente'),
            value: _showOnWidget,
            onChanged: (v) => setState(() => _showOnWidget = v),
          ),
          const Divider(height: 24),
          Text('Intervalo de cambio', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<IntervalType>(
            segments: const [
              ButtonSegment(value: IntervalType.km, label: Text('Por km'), icon: Icon(Icons.speed)),
              ButtonSegment(value: IntervalType.time, label: Text('Por tiempo'), icon: Icon(Icons.calendar_month)),
              ButtonSegment(value: IntervalType.both, label: Text('Ambos'), icon: Icon(Icons.rule)),
            ],
            selected: {_intervalType},
            onSelectionChanged: (s) => setState(() => _intervalType = s.first),
          ),
          const SizedBox(height: 12),
          if (_intervalType == IntervalType.km || _intervalType == IntervalType.both)
            _NumField(
              controller: _intervalKm,
              label: 'Cambiar cada (km)',
              icon: Icons.straighten,
              onChanged: () => setState(() {}),
            ),
          if (_intervalType == IntervalType.time || _intervalType == IntervalType.both) ...[
            const SizedBox(height: 10),
            _NumField(
              controller: _intervalDays,
              label: 'Cambiar cada (días)',
              icon: Icons.event_repeat,
              onChanged: () => setState(() {}),
            ),
          ],
          const SizedBox(height: 16),
          Text('Aviso anticipado', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (_intervalType == IntervalType.km || _intervalType == IntervalType.both)
            _NumField(
              controller: _warnKm,
              label: 'Avisar cuando falten (km)',
              icon: Icons.notification_important_outlined,
              onChanged: () => setState(() {}),
            ),
          if (_intervalType == IntervalType.time || _intervalType == IntervalType.both) ...[
            const SizedBox(height: 10),
            _NumField(
              controller: _warnDays,
              label: 'Avisar cuando falten (días)',
              icon: Icons.notifications_active_outlined,
              onChanged: () => setState(() {}),
            ),
          ],
          const Divider(height: 24),
          Text('Último cambio realizado', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _NumField(
            controller: _lastServiceKm,
            label: 'Kilometraje del último cambio',
            icon: Icons.speed,
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(8),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Fecha del último cambio',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.calendar_today),
              ),
              child: Text(_lastServiceDate == null ? 'Sin fecha (toca para elegir)' : _fmt.format(_lastServiceDate!)),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _registerService,
            icon: const Icon(Icons.add_task),
            label: const Text('Registrar cambio realizado (con precio)'),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text('Historial de cambios', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              Text('${p.history.length} registros', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          if (p.history.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Aún no hay registros. Cuando hagas un cambio, regístralo aquí para guardar el precio y comparar después.'),
              ),
            ),
          for (final r in p.history)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.receipt_long),
                title: Text(_fmt.format(r.date)),
                subtitle: Text([
                  StatusUtils.formatKm(r.kmAtService),
                  if (r.cost != null) _money.format(r.cost),
                  if (r.note != null && r.note!.isNotEmpty) r.note!,
                ].join(' · ')),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteRecord(r),
                ),
              ),
            ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _StatusPreview extends StatelessWidget {
  final int percent;
  final Color color;
  final String label;
  final String name;
  const _StatusPreview({required this.percent, required this.color, required this.label, required this.name});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color.withOpacity(0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withOpacity(0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(StatusUtils.iconForPart(name), color: color, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                Text('$percent%', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: percent / 100.0,
                minHeight: 14,
                backgroundColor: Colors.grey.shade300,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 8),
            Text(label),
          ],
        ),
      ),
    );
  }
}

class _NumField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final VoidCallback? onChanged;
  const _NumField({required this.controller, required this.label, required this.icon, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        prefixIcon: Icon(icon),
      ),
      onChanged: (_) => onChanged?.call(),
    );
  }
}
