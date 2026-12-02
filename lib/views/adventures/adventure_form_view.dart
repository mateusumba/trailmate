import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/adventure_form_controller.dart';
import '../../controllers/load_status.dart';
import '../../models/adventure.dart';
import '../../models/adventure_input.dart';
import '../../models/trail.dart';
import '../../utils/date_time_picker.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/message_banner.dart';

/// Linha editável de um participante (nome + email opcional).
class _Linha {
  _Linha({String nome = '', String email = ''})
      : nome = TextEditingController(text: nome),
        email = TextEditingController(text: email);

  final TextEditingController nome;
  final TextEditingController email;

  bool get preenchida => nome.text.trim().isNotEmpty || email.text.trim().isNotEmpty;

  void dispose() {
    nome.dispose();
    email.dispose();
  }
}

/// VIEW: criar ou editar uma aventura. Campos aceites pela API: percurso (route_id), data e hora,
/// notas e participantes (nome + email). Valida no ecrã e mostra também os erros devolvidos pelo servidor.
class AdventureFormView extends StatefulWidget {
  const AdventureFormView({super.key, this.editing, this.initialTrail});

  final Adventure? editing;
  final Trail? initialTrail;

  @override
  State<AdventureFormView> createState() => _AdventureFormViewState();
}

class _AdventureFormViewState extends State<AdventureFormView> {
  static const _maxParticipantes = 20;

  final _form = GlobalKey<FormState>();
  final _dataKey = GlobalKey<FormFieldState<DateTime>>();
  late final TextEditingController _notas;
  final List<_Linha> _linhas = [];
  final List<_Linha> _removidas = []; // libertadas só no fim (os campos ainda estão no ecrã ao remover)
  int? _routeId;
  DateTime? _dataHora;

  bool get _editar => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _notas = TextEditingController(text: e?.notas ?? '');
    _routeId = e?.routeId ?? widget.initialTrail?.id;
    _dataHora = e?.dataHora;
    for (final p in e?.participantes ?? const <Participant>[]) {
      _linhas.add(_Linha(nome: p.nome, email: p.email ?? ''));
    }
  }

  @override
  void dispose() {
    _notas.dispose();
    for (final l in [..._linhas, ..._removidas]) {
      l.dispose();
    }
    super.dispose();
  }

  String? _validarData() {
    final d = _dataHora;
    if (d == null) return 'Escolhe a data e a hora.';
    if (!_editar && d.isBefore(DateTime.now())) return 'A data e a hora têm de ser no futuro.';
    return null;
  }

  Future<void> _escolherData(FormFieldState<DateTime> campo) async {
    final picker = context.read<DateTimePicker>();
    final agora = DateTime.now();
    final inicial = _dataHora ?? DateTime(agora.year, agora.month, agora.day + 1, 9, 0);
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final diaInicial = DateTime(inicial.year, inicial.month, inicial.day);
    final escolhida = await picker.pick(
      context,
      initial: inicial,
      first: diaInicial.isBefore(hoje) ? diaInicial : hoje,
    );
    if (escolhida == null || !mounted) return;
    setState(() => _dataHora = escolhida);
    campo.didChange(escolhida);
    context.read<AdventureFormController>().clearError();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final input = AdventureInput(
      routeId: _routeId!,
      dataHora: _dataHora!,
      notas: _notas.text,
      participantes: [
        for (final l in _linhas)
          if (l.preenchida) ParticipantInput(nome: l.nome.text.trim(), email: l.email.text.trim()),
      ],
    );

    final controller = context.read<AdventureFormController>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final r = await controller.submit(input);
    if (!r.ok) return; // o erro fica visível no formulário

    navigator.pop(r.adventure);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(_editar ? 'Aventura atualizada' : 'Aventura criada')));
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<AdventureFormController>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_editar ? 'Editar aventura' : 'Nova aventura')),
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
                  _campoData(form),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    key: const Key('adv_notas'),
                    controller: _notas,
                    enabled: !form.saving,
                    minLines: 3,
                    maxLines: 6,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => form.clearError(),
                    decoration: InputDecoration(
                      labelText: 'Notas (opcional)',
                      alignLabelWithHint: true,
                      errorText: form.fieldError('notas'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(child: Text('Participantes', style: theme.textTheme.titleMedium)),
                      if (_linhas.length < _maxParticipantes)
                        TextButton.icon(
                          key: const Key('adv_add_participant'),
                          onPressed: form.saving ? null : () => setState(() => _linhas.add(_Linha())),
                          icon: const Icon(Icons.person_add_alt_1_outlined),
                          label: const Text('Adicionar'),
                        ),
                    ],
                  ),
                  if (_linhas.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        'Ainda sem participantes. Podes adicionar o nome e o email de quem vai contigo.',
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                  for (var i = 0; i < _linhas.length; i++) _linhaParticipante(i, form),
                  const SizedBox(height: AppSpacing.md),
                  LoadingButton(
                    key: const Key('adv_save'),
                    label: _editar ? 'Guardar alterações' : 'Criar aventura',
                    loading: form.saving,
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

  Widget _campoPercurso(AdventureFormController form) {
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

    if (form.trails.isEmpty && widget.editing == null) {
      return const MessageBanner('Ainda não há percursos para escolher. Cria um percurso primeiro.');
    }

    final itens = <DropdownMenuItem<int>>[
      for (final t in form.trails)
        DropdownMenuItem<int>(value: t.id, child: Text(t.nome, maxLines: 1, overflow: TextOverflow.ellipsis)),
    ];
    // Ao editar, garante que o percurso atual existe no seletor mesmo que a lista não o inclua.
    final editing = widget.editing;
    if (editing != null && !form.trails.any((t) => t.id == editing.routeId)) {
      itens.add(DropdownMenuItem<int>(
        value: editing.routeId,
        child: Text(editing.percurso.nome, maxLines: 1, overflow: TextOverflow.ellipsis),
      ));
    }
    final valorInicial = itens.any((i) => i.value == _routeId) ? _routeId : null;

    return DropdownButtonFormField<int>(
      key: const Key('route_dropdown'),
      initialValue: valorInicial,
      isExpanded: true,
      items: itens,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        labelText: 'Percurso',
        prefixIcon: const Icon(Icons.route_outlined),
        errorText: form.fieldError('route_id'),
      ),
      validator: (v) => v == null ? 'Escolhe um percurso.' : null,
      onChanged: form.saving
          ? null
          : (v) {
              setState(() => _routeId = v);
              form.clearError();
            },
    );
  }

  Widget _campoData(AdventureFormController form) {
    return FormField<DateTime>(
      key: _dataKey,
      initialValue: _dataHora,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (_) => _validarData(),
      builder: (campo) => InkWell(
        key: const Key('adv_date_field'),
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: form.saving ? null : () => _escolherData(campo),
        child: InputDecorator(
          isEmpty: _dataHora == null,
          decoration: InputDecoration(
            labelText: 'Data e hora',
            prefixIcon: const Icon(Icons.event_outlined),
            suffixIcon: const Icon(Icons.arrow_drop_down),
            errorText: campo.errorText ?? form.fieldError('data_hora'),
          ),
          child: Text(_dataHora == null ? '' : formatDateTimeFull(_dataHora!)),
        ),
      ),
    );
  }

  Widget _linhaParticipante(int i, AdventureFormController form) {
    final l = _linhas[i];
    return Padding(
      key: ObjectKey(l),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.sm, AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Participante ${i + 1}', style: Theme.of(context).textTheme.labelLarge)),
                  IconButton(
                    key: Key('adv_remove_p$i'),
                    tooltip: 'Remover participante',
                    icon: const Icon(Icons.close),
                    onPressed: form.saving
                        ? null
                        : () => setState(() {
                              _removidas.add(_linhas.removeAt(i));
                              form.clearError();
                            }),
                  ),
                ],
              ),
              TextFormField(
                key: Key('adv_p${i}_nome'),
                controller: l.nome,
                enabled: !form.saving,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (v) => Validators.participanteNome(v, l.email.text),
                onChanged: (_) => form.clearError(),
                decoration: InputDecoration(labelText: 'Nome', errorText: form.fieldError('participantes[$i].nome')),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                key: Key('adv_p${i}_email'),
                controller: l.email,
                enabled: !form.saving,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: Validators.emailOpcional,
                onChanged: (_) => form.clearError(),
                decoration: InputDecoration(labelText: 'Email (opcional)', errorText: form.fieldError('participantes[$i].email')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
