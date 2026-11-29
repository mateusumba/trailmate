import 'package:flutter/material.dart';

import '../config/theme.dart';
import '../models/adventure.dart';
import '../utils/formatters.dart';
import 'badges.dart';

/// Cartão de uma aventura (Início e Agenda): bloco com o dia, percurso, data/hora, participantes e estado.
class AdventureCard extends StatelessWidget {
  const AdventureCard({super.key, required this.adventure, this.onTap, this.showLocation = false});

  final Adventure adventure;
  final VoidCallback? onTap;
  final bool showLocation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suave = theme.colorScheme.onSurfaceVariant;
    final data = adventure.dataHora;

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm + 4),
                ),
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('${data.day}', style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(monthShort(data), style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(adventure.percurso.nome, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(formatWhen(data), style: theme.textTheme.bodyMedium),
                    if (showLocation)
                      Text(
                        adventure.percurso.localizacao,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: suave),
                      ),
                    Text(
                      formatParticipants(adventure.participantes.length),
                      style: theme.textTheme.bodySmall?.copyWith(color: suave),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    StatusBadge(adventure.estado),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
