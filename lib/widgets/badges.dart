import 'package:flutter/material.dart';

import '../config/theme.dart';
import '../models/enums.dart';
import '../utils/ui_extensions.dart';

/// Etiqueta de dificuldade (ponto colorido + texto).
class DifficultyBadge extends StatelessWidget {
  const DifficultyBadge(this.dificuldade, {super.key});
  final Difficulty dificuldade;

  @override
  Widget build(BuildContext context) {
    final cor = dificuldade.color;
    return _Badge(color: cor, label: dificuldade.label, withDot: true);
  }
}

/// Etiqueta do estado de uma aventura.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.estado, {super.key});
  final AdventureStatus estado;

  @override
  Widget build(BuildContext context) => _Badge(color: estado.color, label: estado.label);
}

class _Badge extends StatelessWidget {
  const _Badge({required this.color, required this.label, this.withDot = false});
  final Color color;
  final String label;
  final bool withDot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (withDot) ...[
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
