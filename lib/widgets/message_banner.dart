import 'package:flutter/material.dart';

import '../config/theme.dart';

enum BannerKind { error, info }

/// Caixa de mensagem dentro de um formulário (erro do servidor ou aviso).
class MessageBanner extends StatelessWidget {
  const MessageBanner(this.message, {super.key, this.kind = BannerKind.error});

  final String message;
  final BannerKind kind;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isError = kind == BannerKind.error;
    final background = isError ? scheme.errorContainer : scheme.primaryContainer;
    final foreground = isError ? scheme.onErrorContainer : scheme.onPrimaryContainer;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(isError ? Icons.error_outline : Icons.info_outline, color: foreground),
            const SizedBox(width: AppSpacing.sm + 4),
            Expanded(child: Text(message, style: TextStyle(color: foreground))),
          ],
        ),
      ),
    );
  }
}
