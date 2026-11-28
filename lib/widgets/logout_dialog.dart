import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';

/// Pede confirmação e, se o utilizador aceitar, termina a sessão.
Future<void> confirmLogout(BuildContext context) async {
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
