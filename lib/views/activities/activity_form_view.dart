import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/activities_controller.dart';
import '../../models/activity_input.dart';
import '../../models/adventure.dart';
import '../../models/trail.dart';
import '../../services/trail_service.dart';
import '../../widgets/state_views.dart';

class ActivityFormView extends StatefulWidget {
  const ActivityFormView({super.key, this.adventure});
  final Adventure? adventure;

  @override
  State<ActivityFormView> createState() => _ActivityFormViewState();
}

class _ActivityFormViewState extends State<ActivityFormView> {
  final _formKey = GlobalKey<FormState>();
  final _distance = TextEditingController();
  final _hours = TextEditingController();
  final _minutes = TextEditingController();
  final _notes = TextEditingController();

  List<Trail> _trails = [];
  int? _selectedTrailId;
  DateTime _date = DateTime.now();
  bool _loadingTrails = true;
  bool _saving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    final a = widget.adventure;
    if (a != null) {
      _selectedTrailId = a.routeId;
      _distance.text = a.percurso.distanciaKm.toString().replaceAll('.', ',');
      _hours.text = (a.percurso.duracaoMin ~/ 60).toString();
      _minutes.text = (a.percurso.duracaoMin % 60).toString();
    } else {
      _hours.text = '0';
      _minutes.text = '0';
    }
    _loadTrails();
  }

  Future<void> _loadTrails() async {
    try {
      final result = await context.read<TrailService>().list();
      if (!mounted) return;
      setState(() {
        _trails = result;
        _loadingTrails = false;
        if (_selectedTrailId == null && result.isNotEmpty) _selectedTrailId = result.first.id;
        if (_selectedTrailId != null && !result.any((t) => t.id == _selectedTrailId)) {
          _selectedTrailId = result.isNotEmpty ? result.first.id : null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingTrails = false;
        _loadError = e.toString();
      });
    }
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(today) ? today : _date,
      firstDate: DateTime(today.year - 20),
      lastDate: DateTime(today.year, today.month, today.day),
      helpText: 'Data da atividade',
    );
    if (picked != null) setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTrailId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Seleciona um percurso.')));
      return;
    }
    final distance = double.parse(_distance.text.trim().replaceAll(',', '.'));
    final hours = int.parse(_hours.text.trim());
    final minutes = int.parse(_minutes.text.trim());
    final duration = hours * 60 + minutes;
    if (duration < 1 || duration > 14400) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('A duração deve estar entre 1 minuto e 240 horas.')));
      return;
    }

    setState(() => _saving = true);
    final input = ActivityInput(
      routeId: _selectedTrailId,
      adventureId: widget.adventure?.id,
      data: '${_date.year.toString().padLeft(4, '0')}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
      distanciaKm: distance,
      duracaoMin: duration,
      observacoes: _notes.text,
    );
    final result = await context.read<ActivitiesController>().create(input);
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.ok) {
      Navigator.of(context).pop(result.activity);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.error ?? 'Não foi possível registar a atividade.')));
    }
  }

  @override
  void dispose() {
    _distance.dispose();
    _hours.dispose();
    _minutes.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adventure = widget.adventure;
    Trail? selected;
    for (final trail in _trails) { if (trail.id == _selectedTrailId) selected = trail; }
    return Scaffold(
      appBar: AppBar(title: Text(adventure == null ? 'Registar atividade' : 'Registar atividade')),
      body: _loadingTrails
          ? const LoadingView(message: 'A carregar percursos…')
          : _loadError != null
              ? ErrorView(message: _loadError!, onRetry: _loadTrails)
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      if (adventure != null) ...[
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Text(
                              'Esta atividade ficará associada à aventura "${adventure.percurso.nome}". Ao guardar, a aventura passa automaticamente para Concluída.',
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      DropdownButtonFormField<int>(
                        value: _selectedTrailId,
                        decoration: const InputDecoration(labelText: 'Percurso'),
                        items: [
                          for (final t in _trails)
                            DropdownMenuItem(value: t.id, child: Text(t.nome, overflow: TextOverflow.ellipsis)),
                        ],
                        onChanged: adventure == null ? (v) => setState(() => _selectedTrailId = v) : null,
                        validator: (v) => v == null ? 'Seleciona um percurso.' : null,
                      ),
                      if (selected != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text('${selected.localizacao} · ${selected.tipo.label}', style: Theme.of(context).textTheme.bodySmall),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text('Data: ${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _distance,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Distância real (km)', hintText: 'Ex.: 8,5'),
                        validator: (v) {
                          final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                          if (n == null || n < 0.1 || n > 1000) return 'Indica uma distância entre 0,1 e 1000 km.';
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text('Duração real', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _hours,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Horas'),
                              validator: (v) {
                                final n = int.tryParse((v ?? '').trim());
                                if (n == null || n < 0 || n > 240) return 'Horas inválidas.';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: TextFormField(
                              controller: _minutes,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Minutos'),
                              validator: (v) {
                                final n = int.tryParse((v ?? '').trim());
                                if (n == null || n < 0 || n > 59) return 'Usa um valor entre 0 e 59.';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _notes,
                        maxLines: 4,
                        maxLength: 1000,
                        decoration: const InputDecoration(labelText: 'Observações (opcional)', alignLabelWithHint: true),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.save_outlined),
                        label: Text(_saving ? 'A guardar…' : 'Guardar atividade'),
                      ),
                      if (adventure != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Os valores sugeridos são apenas uma referência. Confirma a distância e a duração efetivamente realizadas.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}
