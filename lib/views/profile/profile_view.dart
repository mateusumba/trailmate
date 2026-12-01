import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/profile_controller.dart';
import '../../services/auth_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/logout_dialog.dart';
import '../activities/activity_navigation.dart';
import 'profile_edit_view.dart';

/// Abre o ecrã de edição do perfil (fora da árvore do HomeView; o AuthController e o AuthService
/// estão no topo da app, por isso só falta criar o ProfileController).
Future<void> openProfileEdit(BuildContext context) {
  final auth = context.read<AuthController>();
  final service = context.read<AuthService>();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChangeNotifierProvider<ProfileController>(
        create: (_) => ProfileController(service, auth),
        child: const ProfileEditView(),
      ),
    ),
  );
}

/// VIEW: separador Perfil. Mostra a conta, dá acesso à edição do perfil e ao histórico,
/// e permite terminar sessão.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    final theme = Theme.of(context);
    final criadoEm = user?.criadoEm;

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
                  if (criadoEm != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Membro desde ${formatDateFull(criadoEm)}',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          key: const Key('profile_edit'),
                          leading: const Icon(Icons.edit_outlined),
                          title: const Text('Editar perfil'),
                          subtitle: const Text('Nome, email e palavra-passe'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => openProfileEdit(context),
                        ),
                        const Divider(),
                        ListTile(
                          key: const Key('profile_history'),
                          leading: const Icon(Icons.history),
                          title: const Text('Histórico e estatísticas'),
                          subtitle: const Text('As tuas atividades e indicadores'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => openHistory(context),
                        ),
                      ],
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