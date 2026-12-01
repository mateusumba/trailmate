import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/favorites_controller.dart';
import '../../controllers/trail_detail_controller.dart';
import '../../utils/formatters.dart';
import '../../widgets/badges.dart';
import '../../widgets/info_tile.dart';
import '../../widgets/message_banner.dart';
import '../../widgets/trail_image.dart';
import '../../widgets/type_badge.dart';
import '../adventures/adventure_navigation.dart';
import 'trail_navigation.dart';
import '../../controllers/trails_controller.dart';

/// VIEW: detalhe de um percurso, com os campos que a API devolve
/// (nome, localização, tipo, dificuldade, distância, duração, descrição e autor).
class TrailDetailView extends StatelessWidget {
  const TrailDetailView({super.key});
  Future<void> _editar(BuildContext context) async {
    final detalhe = context.read<TrailDetailController>();
    final guardado = await openTrailForm(context, trail: detalhe.trail);
    if (guardado != null) detalhe.replace(guardado);
  }

  Future<void> _eliminar(BuildContext context) async {
    final trails = context.read<TrailsController>();
    final id = context.read<TrailDetailController>().trail.id;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar percurso?'),
        content: const Text('Esta ação não pode ser anulada. Se o percurso já tiver aventuras ou atividades, não pode ser eliminado.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Voltar')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmou != true) return;

    final r = await trails.remove(id);
    messenger.hideCurrentSnackBar();
    if (r.ok) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Percurso eliminado')));
    } else {
      messenger.showSnackBar(SnackBar(content: Text(r.error!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final detalhe = context.watch<TrailDetailController>();
    final favoritos = context.watch<FavoritesController>();
    final t = detalhe.trail;
    final isFav = favoritos.isFavorite(t);
    final ocupado = favoritos.isBusy(t.id);
    final theme = Theme.of(context);
    final suave = theme.colorScheme.onSurfaceVariant;

    final textoBotao = isFav ? 'Remover dos favoritos' : 'Adicionar aos favoritos';
    final iconeBotao = Icon(isFav ? Icons.favorite : Icons.favorite_border);
    void acao() => toggleFavoriteWithFeedback(context, t);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Percurso'),
        actions: [
                    if (t.isDono) ...[
            IconButton(
              key: const Key('trail_edit'),
              tooltip: 'Editar percurso',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editar(context),
            ),
            IconButton(
              key: const Key('trail_delete'),
              tooltip: 'Eliminar percurso',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _eliminar(context),
            ),
          ],
          IconButton(
            key: const Key('detail_fav'),
            tooltip: textoBotao,
            onPressed: ocupado ? null : acao,
            icon: isFav ? const Icon(Icons.favorite, color: AppColors.hard) : const Icon(Icons.favorite_border),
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
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: TrailImage(url: t.imagemUrl, type: t.tipo, height: 220),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (detalhe.error != null) ...[
                    MessageBanner(detalhe.error!),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Text(t.nome, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(Icons.place_outlined, size: 18, color: suave),
                      const SizedBox(width: 6),
                      Expanded(child: Text(t.localizacao, style: theme.textTheme.bodyLarge?.copyWith(color: suave))),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      TypeBadge(t.tipo),
                      DifficultyBadge(t.dificuldade),
                      if (t.isDono) const _OwnerPill(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(child: InfoTile(icon: Icons.route_outlined, label: 'Distância', value: formatKm(t.distanciaKm))),
                      const SizedBox(width: AppSpacing.sm + 4),
                      Expanded(child: InfoTile(icon: Icons.timer_outlined, label: 'Duração', value: formatDuration(t.duracaoMin))),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Descrição', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text(t.descricao, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
                  if (t.autorNome.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Icon(Icons.person_outline, size: 18, color: suave),
                        const SizedBox(width: 6),
                        Expanded(child: Text('Criado por ${t.autorNome}', style: theme.textTheme.bodyMedium?.copyWith(color: suave))),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: isFav
                        ? OutlinedButton.icon(
                            key: const Key('detail_fav_button'),
                            onPressed: ocupado ? null : acao,
                            icon: iconeBotao,
                            label: Text(textoBotao),
                          )
                        : FilledButton.icon(
                            key: const Key('detail_fav_button'),
                            onPressed: ocupado ? null : acao,
                            icon: iconeBotao,
                            label: Text(textoBotao),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('detail_plan_button'),
                      onPressed: () => openAdventureForm(context, trail: t),
                      icon: const Icon(Icons.event_outlined),
                      label: const Text('Planear aventura'),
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

class _OwnerPill extends StatelessWidget {
  const _OwnerPill();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Text(
        'O teu percurso',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w700),
      ),
    );
  }
}
