import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/auth_controller.dart';
import '../../widgets/logout_dialog.dart';
import '../activities/activity_navigation.dart';

/// Secção Perfil (versão inicial): mostra os dados da conta e permite terminar sessão.
/// A edição do perfil e a alteração da palavra-passe chegam numa etapa posterior.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Text(
                        user?.iniciais ?? '?',
                        style: theme.textTheme.headlineSmall?.copyWith(color: theme.colorScheme.onPrimaryContainer),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(user?.nome ?? '', textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(user?.email ?? '', textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: AppSpacing.lg),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, color: theme.colorScheme.outline),
                          const SizedBox(width: AppSpacing.md),
                          const Expanded(
                            child: Text('PERFIL...'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.history),
                      title: const Text('Histórico e estatísticas'),
                      subtitle: const Text('Consulta as atividades que registaste.'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => openActivityHistory(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton.icon(
                    onPressed: () => confirmLogout(context),
                    icon: const Icon(Icons.logout),
                    label: const Text('Terminar sessão'),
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
