import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/auth_controller.dart';

/// Área autenticada (provisória). Na Etapa 3 passa a ter a navegação inferior e o dashboard.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  Future<void> _confirmarLogout(BuildContext context) async {
    final auth = context.read<AuthController>();
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Terminar sessão?'),
        content: const Text('Vais ter de iniciar sessão novamente para voltares a entrar.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Terminar sessão')),
        ],
      ),
    );
    if (confirmou == true) await auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('TrailMate'),
        actions: [
          IconButton(
            tooltip: 'Terminar sessão',
            icon: const Icon(Icons.logout),
            onPressed: () => _confirmarLogout(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text('Olá, ${user?.primeiroNome ?? ''}', style: theme.textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(user?.email ?? '', style: theme.textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.verified_user_outlined, color: AppColors.leaf),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sessão iniciada', style: theme.textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.xs),
                        const Text('O dashboard, os percursos e as aventuras chegam nas próximas etapas.'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
