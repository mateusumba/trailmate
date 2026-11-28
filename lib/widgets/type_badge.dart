import 'package:flutter/material.dart';

import '../config/theme.dart';
import '../models/enums.dart';
import '../utils/ui_extensions.dart';

/// Etiqueta do tipo de atividade (ícone + nome).
class TypeBadge extends StatelessWidget {
  const TypeBadge(this.tipo, {super.key});
  final TrailType tipo;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(tipo.icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(tipo.label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}
