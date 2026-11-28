import 'package:flutter/material.dart';

import '../config/theme.dart';
import '../models/trail.dart';
import '../utils/formatters.dart';
import 'badges.dart';
import 'trail_image.dart';
import 'type_badge.dart';

/// Cartão de um percurso (usado no Explorar e nos Favoritos). Não sabe nada de rede:
/// recebe o estado de favorito e os callbacks de quem o usa.
class TrailCard extends StatelessWidget {
  const TrailCard({
    super.key,
    required this.trail,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
    this.favoriteBusy = false,
  });

  final Trail trail;
  final bool isFavorite;
  final bool favoriteBusy;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suave = theme.colorScheme.onSurfaceVariant;

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                TrailImage(url: trail.imagemUrl, type: trail.tipo, height: 150),
                Positioned(
                  top: AppSpacing.sm,
                  right: AppSpacing.sm,
                  child: Material(
                    color: Colors.white.withValues(alpha: 0.92),
                    shape: const CircleBorder(),
                    child: IconButton(
                      key: Key('fav_${trail.id}'),
                      tooltip: isFavorite ? 'Remover dos favoritos' : 'Adicionar aos favoritos',
                      onPressed: favoriteBusy ? null : onToggleFavorite,
                      icon: favoriteBusy
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Icon(
                              isFavorite ? Icons.favorite : Icons.favorite_border,
                              color: isFavorite ? AppColors.hard : theme.colorScheme.onSurface,
                            ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trail.nome, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.place_outlined, size: 16, color: suave),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          trail.localizacao,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(color: suave),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.route_outlined, size: 16, color: suave),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${formatKm(trail.distanciaKm)} · ${formatDuration(trail.duracaoMin)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(color: suave),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [TypeBadge(trail.tipo), DifficultyBadge(trail.dificuldade)],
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
