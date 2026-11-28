import 'package:flutter/material.dart';

import '../config/theme.dart';

/// Logótipo TrailMate (ícone sobre quadrado arredondado verde).
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: Icon(Icons.terrain_rounded, size: size * 0.58, color: scheme.onPrimary),
    );
  }
}

/// Ecrã de arranque enquanto se verifica a sessão guardada.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandLogo(),
            SizedBox(height: AppSpacing.xl),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
