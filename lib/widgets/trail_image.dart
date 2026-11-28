import 'package:flutter/material.dart';

import '../models/enums.dart';
import '../utils/ui_extensions.dart';

/// Imagem de um percurso. Se não houver URL, se estiver a carregar ou se falhar,
/// mostra um fundo verde com o ícone do tipo de atividade (nunca fica um espaço partido).
class TrailImage extends StatelessWidget {
  const TrailImage({super.key, required this.url, required this.type, this.height = 120});

  final String? url;
  final TrailType type;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fallback = _Fallback(type: type, height: height);
    final endereco = url;
    if (endereco == null || endereco.isEmpty) return fallback;

    return Image.network(
      endereco,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => fallback,
      loadingBuilder: (context, child, progress) => progress == null ? child : fallback,
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.type, required this.height});
  final TrailType type;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primaryContainer, scheme.secondaryContainer],
        ),
      ),
      child: Icon(type.icon, size: 44, color: scheme.onPrimaryContainer.withValues(alpha: 0.6)),
    );
  }
}
