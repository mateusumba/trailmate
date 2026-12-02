import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/adventure_detail_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../models/adventure.dart';
import '../../models/enums.dart';
import '../../utils/formatters.dart';
import '../../widgets/badges.dart';
import '../../widgets/info_tile.dart';
import '../../widgets/message_banner.dart';
import '../../widgets/trail_image.dart';
import '../../widgets/type_badge.dart';
import 'adventure_navigation.dart';
import '../activities/activity_navigation.dart';

/// VIEW: detalhe de uma aventura (percurso, data e hora, estado, organizador, notas e participantes)
/// com as ações permitidas pela API: editar, cancelar/reativar e eliminar (sempre com confirmação).
class AdventureDetailView extends StatelessWidget {
  const AdventureDetailView({super.key});

  Future<void> _editar(BuildContext context) async {
    final detalhe = context.read<AdventureDetailController>();
    final atualizada = await openAdventureForm(context, adventure: detalhe.adventure);
    if (atualizada != null) detalhe.replace(atualizada);
  }

  Future<void> _mudarEstado(BuildContext context, AdventureStatus novo) async {
    final detalhe = context.read<AdventureDetailController>();
    final messenger = ScaffoldMessenger.of(context);

    if (novo == AdventureStatus.cancelada) {
      final confirmou = await _confirmar(
        context,
        titulo: 'Cancelar aventura?',
        mensagem: 'A aventura passa ao estado "Cancelada". Podes reativá-la mais tarde.',
        confirmar: 'Cancelar aventura',
      );
      if (!confirmou) return;
    }

    final r = await detalhe.setStatus(novo);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(r.ok ? (novo == AdventureStatus.cancelada ? 'Aventura cancelada' : 'Aventura reativada') : r.error!),
      ));
  }

  Future<void> _eliminar(BuildContext context) async {
    final detalhe = context.read<AdventureDetailController>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final confirmou = await _confirmar(
      context,
      titulo: 'Eliminar aventura?',
      mensagem: 'Esta ação não pode ser anulada. Os participantes registados nesta aventura também serão eliminados.',
      confirmar: 'Eliminar',
    );
    if (!confirmou) return;

    final r = await detalhe.remove();
    messenger.hideCurrentSnackBar();
    if (r.ok) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Aventura eliminada')));
    } else {
      messenger.showSnackBar(SnackBar(content: Text(r.error!)));
    }
  }

  Future<bool> _confirmar(
    BuildContext context, {
    required String titulo,
    required String mensagem,
    required String confirmar,
  }) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: Text(mensagem),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Voltar')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(confirmar)),
        ],
      ),
    );
    return r == true;
  }

  @override
  Widget build(BuildContext context) {
    final detalhe = context.watch<AdventureDetailController>();
    final utilizador = context.watch<AuthController>().user;
    final a = detalhe.adventure;
    final p = a.percurso;
    final theme = Theme.of(context);
    final suave = theme.colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aventura'),
        actions: [
          IconButton(
            key: const Key('adv_edit'),
            tooltip: 'Editar aventura',
            icon: const Icon(Icons.edit_outlined),
            onPressed: detalhe.busy ? null : () => _editar(context),
          ),
          IconButton(
            key: const Key('adv_delete'),
            tooltip: 'Eliminar aventura',
            icon: const Icon(Icons.delete_outline),
            onPressed: detalhe.busy ? null : () => _eliminar(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (detalhe.busy) const LinearProgressIndicator(minHeight: 3),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: TrailImage(url: p.imagemUrl, type: p.tipo, height: 180),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (detalhe.error != null) ...[
                    MessageBanner(detalhe.error!),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Text(p.nome, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(Icons.event_outlined, size: 18, color: suave),
                      const SizedBox(width: 6),
                      Expanded(child: Text(formatDateTimeFull(a.dataHora), style: theme.textTheme.bodyLarge)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.place_outlined, size: 18, color: suave),
                      const SizedBox(width: 6),
                      Expanded(child: Text(p.localizacao, style: theme.textTheme.bodyLarge?.copyWith(color: suave))),
                    ],
                  ),
                  if (utilizador != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.person_outline, size: 18, color: suave),
                        const SizedBox(width: 6),
                        Expanded(child: Text('Organizada por ${utilizador.nome}', style: theme.textTheme.bodyMedium?.copyWith(color: suave))),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [StatusBadge(a.estado), TypeBadge(p.tipo), DifficultyBadge(p.dificuldade)],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(child: InfoTile(icon: Icons.route_outlined, label: 'Distância', value: formatKm(p.distanciaKm))),
                      const SizedBox(width: AppSpacing.sm + 4),
                      Expanded(child: InfoTile(icon: Icons.timer_outlined, label: 'Duração', value: formatDuration(p.duracaoMin))),
                    ],
                  ),
                  if ((a.notas ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text('Notas', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Text(a.notas!, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Text('Participantes (${a.participantes.length})', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  if (a.participantes.isEmpty)
                    Text(
                      'Ainda sem participantes. Usa "Editar aventura" para adicionar quem vai contigo.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: suave),
                    )
                  else
                    for (final pessoa in a.participantes) _ParticipantTile(participant: pessoa),
                  const SizedBox(height: AppSpacing.lg),
                  if (a.estado == AdventureStatus.planeada) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('adv_record_activity'),
                        onPressed: detalhe.busy
                            ? null
                            : () async {
                                final saved = await openActivityForm(context, adventure: a);
                                if (saved != null && context.mounted) {
                                  await detalhe.refresh();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Atividade registada. A aventura foi concluída.')),
                                    );
                                  }
                                }
                              },
                        icon: const Icon(Icons.add_task_outlined),
                        label: const Text('Registar atividade'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('adv_cancel'),
                        onPressed: detalhe.busy ? null : () => _mudarEstado(context, AdventureStatus.cancelada),
                        icon: const Icon(Icons.event_busy_outlined),
                        label: const Text('Cancelar aventura'),
                      ),
                    ),
                  ],
                  if (a.estado == AdventureStatus.cancelada)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('adv_reactivate'),
                        onPressed: detalhe.busy ? null : () => _mudarEstado(context, AdventureStatus.planeada),
                        icon: const Icon(Icons.event_repeat_outlined),
                        label: const Text('Reativar aventura'),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParticipantTile extends StatelessWidget {
  const _ParticipantTile({required this.participant});
  final Participant participant;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nome = participant.nome.trim();
    final email = participant.email;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Text(
              nome.isEmpty ? '?' : nome[0].toUpperCase(),
              style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
            ),
          ),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyLarge),
                if (email != null && email.isNotEmpty)
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
