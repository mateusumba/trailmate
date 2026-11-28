import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/connection_controller.dart';
import '../../widgets/state_views.dart';

/// VIEW (MVC) temporária da Etapa 1: confirma que a app consegue falar com a API.
/// Na Etapa 2 passa a ser substituída pelo ecrã de arranque/login.
class ConnectionView extends StatelessWidget {
  const ConnectionView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ConnectionController>();
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Icon(Icons.terrain_rounded, size: 56, color: theme.colorScheme.onPrimary),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('TrailMate', style: theme.textTheme.headlineMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Descobre, planeia e regista as tuas aventuras ao ar livre.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  switch (c.status) {
                    ConnectionStatus.checking => const LoadingView(message: 'A ligar ao servidor…'),
                    ConnectionStatus.online => Column(
                        children: [
                          const Icon(Icons.check_circle_rounded, size: 48, color: AppColors.leaf),
                          const SizedBox(height: AppSpacing.sm),
                          Text('Ligação à API estabelecida', style: theme.textTheme.titleMedium),
                          const SizedBox(height: AppSpacing.lg),
                          OutlinedButton.icon(
                            onPressed: c.check,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Verificar de novo'),
                          ),
                        ],
                      ),
                    ConnectionStatus.offline => ErrorView(
                        message: c.error ?? 'Sem ligação ao servidor.',
                        onRetry: c.check,
                      ),
                  },
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    c.baseUrl,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
