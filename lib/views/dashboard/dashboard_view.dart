import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/navigation_controller.dart';
import '../../models/adventure.dart';
import '../../models/dashboard.dart';
import '../../models/trail.dart';
import '../../utils/formatters.dart';
import '../../utils/ui_extensions.dart';
import '../../widgets/badges.dart';
import '../../widgets/logout_dialog.dart';
import '../../widgets/message_banner.dart';
import '../../widgets/state_views.dart';
import '../../widgets/trail_image.dart';

/// VIEW: ecrã inicial. Só apresenta o que o DashboardController tem (dados reais de GET /dashboard)
/// e pede ao NavigationController para mudar de secção nos atalhos.
class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final dash = context.watch<DashboardController>();
    final nome = context.watch<AuthController>().user?.primeiroNome ?? '';
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Início'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: dash.isLoading ? null : dash.load,
          ),
          IconButton(
            tooltip: 'Terminar sessão',
            icon: const Icon(Icons.logout),
            onPressed: () => confirmLogout(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: dash.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Olá, $nome', style: theme.textTheme.headlineMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Pronto para a próxima aventura?',
                      style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (dash.error != null && dash.data != null) ...[
                      MessageBanner('Não foi possível atualizar os dados. ${dash.error}'),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    switch (dash.status) {
                      DashboardStatus.loading => const SizedBox(
                          height: 240,
                          child: LoadingView(message: 'A carregar…'),
                        ),
                      DashboardStatus.error => Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                          child: ErrorView(message: dash.error ?? 'Erro desconhecido.', onRetry: dash.load),
                        ),
                      DashboardStatus.loaded => _Loaded(data: dash.data!),
                    },
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.data});
  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final nav = context.read<NavigationController>();
    final theme = Theme.of(context);
    final resumo = data.resumo;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _StatTile(icon: Icons.flag_outlined, value: '${resumo.totalAtividades}', label: 'Atividades')),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _StatTile(icon: Icons.route_outlined, value: formatKm(resumo.distanciaTotalKm), label: 'Distância')),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _StatTile(icon: Icons.timer_outlined, value: formatDuration(resumo.tempoTotalMin), label: 'Tempo')),
          ],
        ),
        if (resumo.totalAtividades == 0) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Ainda não registaste nenhuma atividade.',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: _QuickAction(
                icon: Icons.explore_outlined,
                label: 'Explorar percursos',
                onTap: () => nav.select(AppTab.explorar),
              ),
            ),
            Expanded(
              child: _QuickAction(
                icon: Icons.calendar_month_outlined,
                label: 'Minha agenda',
                onTap: () => nav.select(AppTab.agenda),
              ),
            ),
            Expanded(
              child: _QuickAction(
                icon: Icons.favorite_border,
                label: 'Os meus favoritos',
                onTap: () => nav.select(AppTab.favoritos),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _SectionHeader(title: 'Próximas aventuras', actionLabel: 'Ver tudo', onAction: () => nav.select(AppTab.agenda)),
        const SizedBox(height: AppSpacing.sm),
        if (data.proximasAventuras.isEmpty)
          _EmptyCard(
            icon: Icons.event_available_outlined,
            title: 'Sem aventuras planeadas',
            message: 'Escolhe um percurso e agenda a tua próxima saída.',
            actionLabel: 'Procurar percursos',
            onAction: () => nav.select(AppTab.explorar),
          )
        else
          for (final a in data.proximasAventuras) ...[
            _AdventureCard(adventure: a),
            const SizedBox(height: AppSpacing.sm),
          ],
        const SizedBox(height: AppSpacing.md),
        _SectionHeader(title: 'Percursos recomendados', actionLabel: 'Ver todos', onAction: () => nav.select(AppTab.explorar)),
        const SizedBox(height: AppSpacing.sm),
        if (data.percursosRecomendados.isEmpty)
          const _EmptyCard(
            icon: Icons.landscape_outlined,
            title: 'Sem sugestões de momento',
            message: 'Quando houver percursos que ainda não guardaste nos favoritos, aparecem aqui.',
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final t in data.percursosRecomendados) ...[
                  _TrailCard(trail: t),
                  const SizedBox(width: AppSpacing.sm + 4),
                ],
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + 4, vertical: AppSpacing.md),
        child: Column(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.sm),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: theme.textTheme.titleLarge)),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.xs),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, shape: BoxShape.circle),
              child: Icon(icon, color: theme.colorScheme.onPrimaryContainer),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelLarge),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.actionLabel, required this.onAction});
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge),
        ),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.icon, required this.title, required this.message, this.actionLabel, this.onAction});
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Icon(icon, size: 40, color: theme.colorScheme.outline),
              const SizedBox(height: AppSpacing.sm),
              Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.md),
                OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AdventureCard extends StatelessWidget {
  const _AdventureCard({required this.adventure});
  final Adventure adventure;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = adventure.dataHora;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppRadius.sm + 4),
              ),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${data.day}', style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(monthShort(data), style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(adventure.percurso.nome, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(formatWhen(data), style: theme.textTheme.bodyMedium),
                  Text(
                    formatParticipants(adventure.participantes.length),
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  StatusBadge(adventure.estado),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrailCard extends StatelessWidget {
  const _TrailCard({required this.trail});
  final Trail trail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suave = theme.colorScheme.onSurfaceVariant;

    return SizedBox(
      width: 240,
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TrailImage(url: trail.imagemUrl, type: trail.tipo),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm + 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trail.nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.place_outlined, size: 16, color: suave),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(trail.localizacao, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall?.copyWith(color: suave)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(trail.tipo.icon, size: 16, color: suave),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${formatKm(trail.distanciaKm)} · ${formatDuration(trail.duracaoMin)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(color: suave),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DifficultyBadge(trail.dificuldade),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
