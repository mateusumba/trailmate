import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/activity_form_controller.dart';
import '../../controllers/load_status.dart';
import '../../models/activity_input.dart';
import '../../models/adventure.dart';
import '../../models/trail.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/message_banner.dart';

/// VIEW: registar uma atividade (data, distância, duração e observações).
/// Se vier de uma aventura, o percurso é o da aventura; caso contrário escolhe-se na lista.
/// A distância e a duração começam com os valores do percurso e podem ser corrigidas.
class ActivityFormView extends StatefulWidget {
  const ActivityFormView({super.key, this.adventure, this.initialTrail});

  final Adventure? adventure;
  final Trail? initialTrail;

  @override
  State<ActivityFormView> createState() => _ActivityFormViewState();
}

class _ActivityFormViewState extends State<ActivityFormView> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _distancia;
  late final TextEditingController _duracao;
  final _observacoes = TextEditingController();
  int? _routeId;
  late DateTime _data;
  bool _editouMedidas = false; // se o utilizador já mexeu nos valores, não os voltamos a sugerir

  @override
  void initState() {
    super.initState();
    final hoje = DateTime.now();
    _data = DateTime(hoje.year, hoje.month, hoje.day);
    final a = widget.adventure;
    final t = widget.initialTrail;
    _routeId = a?.routeId ?? t?.id;
    final km = a?.percurso.distanciaKm ?? t?.distanciaKm;
    final minutos = a?.percurso.duracaoMin ?? t?.duracaoMin;
    _distancia = TextEditingController(text: km == null ? '' : _kmParaTexto(km));
    _duracao = TextEditingController(text: minutos == null ? '' : '$minutos');
  }

  @override
  void dispose() {
    _distancia.dispose();
    _duracao.dispose();
    _observacoes.dispose();
    super.dispose();
  }

  // 8.7 -> "8,7"; 49.0 -> "49"
  static String _kmParaTexto(double km) {
    var s = km.toString();
    if (s.endsWith('.0')) s = s.substring(0, s.length - 2);
    return s.replaceAll('.', ',');
  }

  Future<void> _escolherData() async {
    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data.isAfter(hoje) ? hoje : _data,
      firstDate: DateTime(hoje.year - 5),
      lastDate: hoje, // não se registam atividades no futuro (o servidor também recusa)
      helpText: 'Data da atividade',
    );
    if (escolhida == null || !mounted) return;
    setState(() => _data = escolhida);
    context.read<ActivityFormController>().clearError();
  }

  void _aoEscolherPercurso(int? id, List<Trail> trails) {
    setState(() => _routeId = id);
    context.read<ActivityFormController>().clearError();
    if (id == null || _editouMedidas) return;
    final t = trails.where((x) => x.id == id).firstOrNull;
    if (t == null) return;
    _distancia.text = _kmParaTexto(t.distanciaKm);
    _duracao.text = '${t.duracaoMin}';
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final a = widget.adventure;
    final input = ActivityInput(
      routeId: a == null ? _routeId : null,
      adventureId: a?.id,
      data: _data,
      distanciaKm: Validators.parseDecimal(_distancia.text)!,
      duracaoMin: int.parse(_duracao.text.trim()),
      observacoes: _observacoes.text,
    );

    final controller = context.read<ActivityFormController>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final r = await controller.submit(input);
    if (!r.ok) return; // o erro fica visível no formulário

    navigator.pop(r.activity);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Atividade registada')));
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<ActivityFormController>();
    final saving = form.saving;

    return Scaffold(
      appBar: AppBar(title: const Text('Registar atividade')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (form.error != null) ...[
                    MessageBanner(form.error!),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _campoPercurso(form),
                  const SizedBox(height: AppSpacing.md),
                  InkWell(
                    key: const Key('activity_date'),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    onTap: saving ? null : _escolherData,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Data',
                        prefixIcon: const Icon(Icons.event_outlined),
                        suffixIcon: const Icon(Icons.arrow_drop_down),
                        errorText: form.fieldError('data'),
                      ),
                      child: Text(formatDateFull(_data)),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const Key('activity_distancia'),
                          controller: _distancia,
                          enabled: !saving,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          textInputAction: TextInputAction.next,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: Validators.distanciaKm,
                          onChanged: (_) {
                            _editouMedidas = true;
                            form.clearError();
                          },
                          decoration: InputDecoration(
                            labelText: 'Distância (km)',
                            prefixIcon: const Icon(Icons.route_outlined),
                            errorText: form.fieldError('distancia_km'),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm + 4),
                      Expanded(
                        child: TextFormField(
                          key: const Key('activity_duracao'),
                          controller: _duracao,
                          enabled: !saving,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          textInputAction: TextInputAction.next,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: Validators.duracaoMin,
                          onChanged: (_) {
                            _editouMedidas = true;
                            form.clearError();
                          },
                          decoration: InputDecoration(
                            labelText: 'Duração (min)',
                            prefixIcon: const Icon(Icons.timer_outlined),
                            errorText: form.fieldError('duracao_min'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    key: const Key('activity_observacoes'),
                    controller: _observacoes,
                    enabled: !saving,
                    minLines: 3,
                    maxLines: 6,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: Validators.observacoes,
                    onChanged: (_) => form.clearError(),
                    decoration: InputDecoration(
                      labelText: 'Observações (opcional)',
                      alignLabelWithHint: true,
                      errorText: form.fieldError('observacoes'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LoadingButton(
                    key: const Key('activity_save'),
                    label: 'Registar atividade',
                    loading: saving,
                    onPressed: _guardar,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _campoPercurso(ActivityFormController form) {
    final a = widget.adventure;
    if (a != null) {
      // Vem de uma aventura: o percurso não se pode mudar.
      return Card(
        child: ListTile(
          leading: const Icon(Icons.route_outlined),
          title: Text(a.percurso.nome),
          subtitle: Text('Aventura de ${formatDateTimeFull(a.dataHora)}'),
        ),
      );
    }

    switch (form.trailsStatus) {
      case LoadStatus.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Center(child: CircularProgressIndicator()),
        );
      case LoadStatus.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MessageBanner('Não foi possível carregar os percursos. ${form.trailsError ?? ''}'),
            TextButton(onPressed: form.loadTrails, child: const Text('Tentar de novo')),
          ],
        );
      case LoadStatus.loaded:
        break;
    }

    if (form.trails.isEmpty) {
      return const MessageBanner('Ainda não há percursos para escolher. Cria um percurso primeiro.');
    }

    final valorInicial = form.trails.any((t) => t.id == _routeId) ? _routeId : null;
    return DropdownButtonFormField<int>(
      key: const Key('activity_route'),
      initialValue: valorInicial,
      isExpanded: true,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      items: [
        for (final t in form.trails)
          DropdownMenuItem<int>(value: t.id, child: Text(t.nome, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
      decoration: InputDecoration(
        labelText: 'Percurso',
        prefixIcon: const Icon(Icons.route_outlined),
        errorText: form.fieldError('route_id'),
      ),
      validator: (v) => v == null ? 'Escolhe um percurso.' : null,
      onChanged: form.saving ? null : (v) => _aoEscolherPercurso(v, form.trails),
    );
  }
}