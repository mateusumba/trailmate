import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/trail_form_controller.dart';
import '../../models/enums.dart';
import '../../models/trail.dart';
import '../../models/trail_input.dart';
import '../../utils/ui_extensions.dart';
import '../../utils/validators.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/message_banner.dart';

/// VIEW: criar ou editar um percurso. Valida no ecrã (Validators) e mostra também
/// os erros que o servidor devolver (por campo ou numa caixa no topo).
class TrailFormView extends StatefulWidget {
  const TrailFormView({super.key, this.editing});

  /// Se vier preenchido, o ecrã edita este percurso; se for null, cria um novo.
  final Trail? editing;

  @override
  State<TrailFormView> createState() => _TrailFormViewState();
}

class _TrailFormViewState extends State<TrailFormView> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _localizacao;
  late final TextEditingController _distancia;
  late final TextEditingController _duracao;
  late final TextEditingController _imagem;
  late final TextEditingController _descricao;
  TrailType? _tipo;
  Difficulty? _dificuldade;

  bool get _editar => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final t = widget.editing;
    _nome = TextEditingController(text: t?.nome ?? '');
    _localizacao = TextEditingController(text: t?.localizacao ?? '');
    _distancia = TextEditingController(text: t == null ? '' : _kmParaTexto(t.distanciaKm));
    _duracao = TextEditingController(text: t == null ? '' : '${t.duracaoMin}');
    _imagem = TextEditingController(text: t?.imagemUrl ?? '');
    _descricao = TextEditingController(text: t?.descricao ?? '');
    _tipo = t?.tipo;
    _dificuldade = t?.dificuldade;
  }

  @override
  void dispose() {
    _nome.dispose();
    _localizacao.dispose();
    _distancia.dispose();
    _duracao.dispose();
    _imagem.dispose();
    _descricao.dispose();
    super.dispose();
  }

  // 8.7 -> "8,7"; 49.0 -> "49"
  static String _kmParaTexto(double km) {
    var s = km.toString();
    if (s.endsWith('.0')) s = s.substring(0, s.length - 2);
    return s.replaceAll('.', ',');
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final input = TrailInput(
      nome: _nome.text,
      descricao: _descricao.text,
      localizacao: _localizacao.text,
      distanciaKm: Validators.parseDecimal(_distancia.text)!,
      duracaoMin: int.parse(_duracao.text.trim()),
      dificuldade: _dificuldade!,
      tipo: _tipo!,
      imagemUrl: _imagem.text,
    );

    final controller = context.read<TrailFormController>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final r = await controller.submit(input);
    if (!r.ok) return; // o erro fica visível no formulário

    navigator.pop(r.trail);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(_editar ? 'Percurso atualizado' : 'Percurso criado')));
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<TrailFormController>();
    final saving = form.saving;

    return Scaffold(
      appBar: AppBar(title: Text(_editar ? 'Editar percurso' : 'Novo percurso')),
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
                  TextFormField(
                    key: const Key('trail_nome'),
                    controller: _nome,
                    enabled: !saving,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: Validators.nomePercurso,
                    onChanged: (_) => form.clearError(),
                    decoration: InputDecoration(
                      labelText: 'Nome do percurso',
                      prefixIcon: const Icon(Icons.signpost_outlined),
                      errorText: form.fieldError('nome'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    key: const Key('trail_localizacao'),
                    controller: _localizacao,
                    enabled: !saving,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: Validators.localizacao,
                    onChanged: (_) => form.clearError(),
                    decoration: InputDecoration(
                      labelText: 'Localização',
                      prefixIcon: const Icon(Icons.place_outlined),
                      errorText: form.fieldError('localizacao'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<TrailType>(
                    key: const Key('trail_tipo'),
                    initialValue: _tipo,
                    isExpanded: true,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: (v) => v == null ? 'Escolhe o tipo de atividade.' : null,
                    decoration: InputDecoration(
                      labelText: 'Tipo de atividade',
                      prefixIcon: const Icon(Icons.hiking),
                      errorText: form.fieldError('tipo'),
                    ),
                    items: [
                      for (final t in TrailType.values)
                        DropdownMenuItem<TrailType>(
                          value: t,
                          child: Row(
                            children: [Icon(t.icon, size: 20), const SizedBox(width: AppSpacing.sm), Text(t.label)],
                          ),
                        ),
                    ],
                    onChanged: saving
                        ? null
                        : (v) {
                            setState(() => _tipo = v);
                            form.clearError();
                          },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<Difficulty>(
                    key: const Key('trail_dificuldade'),
                    initialValue: _dificuldade,
                    isExpanded: true,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: (v) => v == null ? 'Escolhe a dificuldade.' : null,
                    decoration: InputDecoration(
                      labelText: 'Dificuldade',
                      prefixIcon: const Icon(Icons.speed_outlined),
                      errorText: form.fieldError('dificuldade'),
                    ),
                    items: [
                      for (final d in Difficulty.values)
                        DropdownMenuItem<Difficulty>(
                          value: d,
                          child: Row(
                            children: [
                              Icon(Icons.circle, size: 12, color: d.color),
                              const SizedBox(width: AppSpacing.sm),
                              Text(d.label),
                            ],
                          ),
                        ),
                    ],
                    onChanged: saving
                        ? null
                        : (v) {
                            setState(() => _dificuldade = v);
                            form.clearError();
                          },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const Key('trail_distancia'),
                          controller: _distancia,
                          enabled: !saving,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          textInputAction: TextInputAction.next,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: Validators.distanciaKm,
                          onChanged: (_) => form.clearError(),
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
                          key: const Key('trail_duracao'),
                          controller: _duracao,
                          enabled: !saving,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          textInputAction: TextInputAction.next,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: Validators.duracaoMin,
                          onChanged: (_) => form.clearError(),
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
                    key: const Key('trail_imagem'),
                    controller: _imagem,
                    enabled: !saving,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: Validators.imagemUrl,
                    onChanged: (_) => form.clearError(),
                    decoration: InputDecoration(
                      labelText: 'URL da imagem (opcional)',
                      prefixIcon: const Icon(Icons.image_outlined),
                      errorText: form.fieldError('imagem_url'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    key: const Key('trail_descricao'),
                    controller: _descricao,
                    enabled: !saving,
                    minLines: 4,
                    maxLines: 8,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: Validators.descricaoPercurso,
                    onChanged: (_) => form.clearError(),
                    decoration: InputDecoration(
                      labelText: 'Descrição',
                      alignLabelWithHint: true,
                      errorText: form.fieldError('descricao'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LoadingButton(
                    key: const Key('trail_save'),
                    label: _editar ? 'Guardar alterações' : 'Criar percurso',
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
}