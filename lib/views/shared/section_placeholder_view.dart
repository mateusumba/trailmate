import 'package:flutter/material.dart';

import '../../widgets/state_views.dart';

/// Secção ainda sem conteúdo (será implementada numa etapa seguinte).
/// Mostra um estado vazio claro, sem dados nem botões inventados.
class SectionPlaceholderView extends StatelessWidget {
  const SectionPlaceholderView({super.key, required this.title, required this.icon, required this.message});

  final String title;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: EmptyView(icon: icon, title: 'Em breve', message: message),
    );
  }
}
