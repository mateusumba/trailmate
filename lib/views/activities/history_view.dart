import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/activities_controller.dart';
import '../../controllers/load_status.dart';
import '../../models/activity.dart';
import '../../models/enums.dart';
import '../../utils/formatters.dart';
import '../../utils/ui_extensions.dart';
import '../../widgets/state_views.dart';
import 'activity_navigation.dart';

/// VIEW: histórico de atividades e indicadores pessoais (totais, distância por mês e por tipo).
/// Os dados vêm de GET /activities e GET /activities/stats.
class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  Future<void> _eliminar(BuildContext context, Activity a) async {
    final c = context.read<ActivitiesController>();
    final messenger = ScaffoldMessenger.of(context);

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar atividade?'),
        content: Text('O registo de "${a.percurso.nome}" será eliminado e as estatísticas atualizadas.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Voltar')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmou != true) return;

    final r = await c.remove(a.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(r.ok ? 'Atividade eliminada' : r.error!)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ActivitiesController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: c.isRefreshing ? null : c.load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        key: const Key('new_activity'),
        onPressed: () => openActivityForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Registar atividade'),
      ),
      body: _corpo(context, c),
    );
  }

  Widget _corpo(BuildContext context, ActivitiesController c) {
    switch (c.status) {
      case LoadStatus.loading:
        return const LoadingView(message: 'A carregar histórico…');
      case LoadStatus.error:
        return ErrorView(message: c.error ?? 'Erro desconhecido.', onRetry: c.load);
      case LoadStatus.loaded:
        break;
    }

    if (c.stats.totalAtividades == 0 && c.activities.isEmpty && c.tipo == null) {
      return EmptyView(
        icon: Icons.history,
        title: 'Ainda não registaste atividades',
        message: 'Regista a tua primeira saída para veres aqui o histórico e as estatísticas.',
        action: FilledButton(
          key: const Key('empty_new_activity'),
          onPressed: () => openActivityForm(context),
          child: const Text('Registar atividade'),
        ),
      );
    }

    final theme = Theme.of(context);
    final suave = theme.colorScheme.onSurfaceVariant;
    final stats = c.stats;

    return RefreshIndicator(
      onRefresh: c.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 88),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (c.isRefreshing) const LinearProgressIndicator(minHeight: 3),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(child: _StatCard(icon: Icons.flag_outlined, value: '${stats.totalAtividades}', label: 'Atividades')),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: _StatCard(icon: Icons.route_outlined, value: formatKm(stats.distanciaTotalKm), label: 'Distância')),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: _StatCard(icon: Icons.timer_outlined, value: formatDuration(stats.tempoTotalMin), label: 'Tempo')),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Distância nos últimos 6 meses', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: _GraficoMensal(porMes: stats.porMes),
                    ),
                  ),
                  if (stats.porTipo.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text('Por tipo de atividade', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                        child: Column(children: [for (final t in stats.porTipo) _LinhaTipo(stat: t)]),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Text('Atividades', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final t in TrailType.values)
                          Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.sm),
                            child: FilterChip(
                              label: Text(t.label),
                              avatar: Icon(t.icon, size: 18),
                              selected: c.tipo == t,
                              onSelected: (_) => c.toggleTipo(t),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (c.activities.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Text('Sem atividades deste tipo.', style: theme.textTheme.bodyMedium?.copyWith(color: suave)),
                    )
                  else
                    for (final a in c.activities)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _AtividadeCard(activity: a, onDelete: () => _eliminar(context, a)),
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

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.sm),
        child: Column(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.xs),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: theme.textTheme.titleMedium)),
            Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

/// Gráfico de barras simples (sem bibliotecas): km por mês nos últimos 6 meses.
/// A API só devolve os meses com atividades, por isso os restantes aparecem a zero.
class _GraficoMensal extends StatelessWidget {
  const _GraficoMensal({required this.porMes});
  final List<MonthStat> porMes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final agora = DateTime.now();
    final meses = [for (var i = 5; i >= 0; i--) DateTime(agora.year, agora.month - i)];
    String chave(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

    final km = {for (final m in porMes) m.mes: m.distanciaKm};
    final maximo = km.values.fold<double>(0, (a, b) => b > a ? b : a);

    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final mes in meses)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if ((km[chave(mes)] ?? 0) > 0)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(formatKm(km[chave(mes)]!), style: theme.textTheme.labelSmall),
                    ),
                  const SizedBox(height: 4),
                  Container(
                    height: (km[chave(mes)] ?? 0) > 0 ? 8 + 80 * (km[chave(mes)]! / maximo) : 4,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: (km[chave(mes)] ?? 0) > 0 ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.sm)),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(monthShort(mes), style: theme.textTheme.labelSmall),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LinhaTipo extends StatelessWidget {
  const _LinhaTipo({required this.stat});
  final TypeStat stat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = stat.totalAtividades;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(stat.tipo.icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(child: Text(stat.tipo.label, style: theme.textTheme.bodyLarge)),
          Text(
            '$n ${n == 1 ? 'atividade' : 'atividades'} · ${formatKm(stat.distanciaKm)}',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _AtividadeCard extends StatelessWidget {
  const _AtividadeCard({required this.activity, required this.onDelete});
  final Activity activity;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suave = theme.colorScheme.onSurfaceVariant;
    final a = activity;
    final obs = (a.observacoes ?? '').trim();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm + 4, AppSpacing.sm, AppSpacing.sm + 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(a.percurso.tipo.icon, color: theme.colorScheme.onPrimaryContainer),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.percurso.nome, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(formatDayHeader(a.data), style: theme.textTheme.bodyMedium?.copyWith(color: suave)),
                  const SizedBox(height: 4),
                  Text('${formatKm(a.distanciaKm)} · ${formatDuration(a.duracaoMin)}', style: theme.textTheme.bodyMedium),
                  if (obs.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(obs, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall?.copyWith(color: suave)),
                  ],
                ],
              ),
            ),
            IconButton(
              key: Key('delete_activity_${a.id}'),
              tooltip: 'Eliminar atividade',
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}