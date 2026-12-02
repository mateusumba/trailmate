import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/activities_controller.dart';
import '../../controllers/load_status.dart';
import '../../models/activity.dart';
import '../../models/activity_stats.dart';
import '../../models/enums.dart';
import '../../utils/formatters.dart';
import '../../widgets/state_views.dart';
import 'activity_navigation.dart';

class ActivityHistoryView extends StatelessWidget {
  const ActivityHistoryView({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Atividades'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Histórico', icon: Icon(Icons.history)),
                Tab(text: 'Estatísticas', icon: Icon(Icons.insights_outlined)),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Atualizar',
                onPressed: () => context.read<ActivitiesController>().load(),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: const TabBarView(children: [_ActivityListTab(), _ActivityStatsTab()]),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => openActivityForm(context),
            icon: const Icon(Icons.add),
            label: const Text('Registar'),
          ),
        ),
      );
}

class _ActivityListTab extends StatelessWidget {
  const _ActivityListTab();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ActivitiesController>();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: c.typeFilter?.name ?? 'todas',
                  decoration: const InputDecoration(labelText: 'Tipo', isDense: true),
                  items: [
                    const DropdownMenuItem(value: 'todas', child: Text('Todos')),
                    for (final t in TrailType.values) DropdownMenuItem(value: t.name, child: Text(t.label)),
                  ],
                  onChanged: (v) => c.setTypeFilter(v == null || v == 'todas' ? null : TrailType.fromApi(v)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: DropdownButtonFormField<ActivityPeriod>(
                  value: c.period,
                  decoration: const InputDecoration(labelText: 'Período', isDense: true),
                  items: const [
                    DropdownMenuItem(value: ActivityPeriod.todas, child: Text('Sempre')),
                    DropdownMenuItem(value: ActivityPeriod.esteMes, child: Text('Este mês')),
                    DropdownMenuItem(value: ActivityPeriod.ultimosTresMeses, child: Text('3 meses')),
                  ],
                  onChanged: (v) { if (v != null) c.setPeriod(v); },
                ),
              ),
            ],
          ),
        ),
        if (c.listError != null && c.activities.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(c.listError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        Expanded(child: _ActivityListContent(activities: c.activities, status: c.listStatus, error: c.listError)),
      ],
    );
  }
}

class _ActivityListContent extends StatelessWidget {
  const _ActivityListContent({required this.activities, required this.status, this.error});
  final List<Activity> activities;
  final LoadStatus status;
  final String? error;

  @override
  Widget build(BuildContext context) {
    if (status == LoadStatus.loading) return const LoadingView(message: 'A carregar atividades…');
    if (status == LoadStatus.error && activities.isEmpty) return ErrorView(message: error ?? 'Não foi possível carregar as atividades.');
    if (activities.isEmpty) {
      return const EmptyView(
        icon: Icons.directions_walk_outlined,
        title: 'Ainda sem atividades',
        message: 'Regista uma atividade para começares a acompanhar o teu progresso.',
      );
    }
    return RefreshIndicator(
      onRefresh: () => context.read<ActivitiesController>().loadActivities(force: true),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 96),
        itemCount: activities.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final a = activities[index];
          final showDate = index == 0 || !_sameDay(a.data, activities[index - 1].data);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showDate)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
                  child: Text(_dateLabel(a.data), style: Theme.of(context).textTheme.labelLarge),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Icon(_iconFor(a.percurso.tipo))),
                title: Text(a.percurso.nome, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${formatKm(a.distanciaKm)} · ${formatDuration(a.duracaoMin)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openActivityDetail(context, a),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ActivityStatsTab extends StatelessWidget {
  const _ActivityStatsTab();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ActivitiesController>();
    final stats = c.stats;
    if (c.statsStatus == LoadStatus.loading && stats == null) {
      return const LoadingView(message: 'A carregar estatísticas…');
    }
    if (c.statsStatus == LoadStatus.error && stats == null) {
      return ErrorView(message: c.statsError ?? 'Não foi possível carregar as estatísticas.', onRetry: c.loadStats);
    }
    if (stats == null || stats.totalAtividades == 0) {
      return const EmptyView(
        icon: Icons.insights_outlined,
        title: 'Ainda não há estatísticas',
        message: 'As tuas estatísticas aparecem aqui depois de registares atividades.',
      );
    }
    final mediaKm = stats.distanciaTotalKm / stats.totalAtividades;
    final velocidade = stats.tempoTotalMin == 0 ? 0.0 : stats.distanciaTotalKm / (stats.tempoTotalMin / 60);
    return RefreshIndicator(
      onRefresh: c.loadStats,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (c.statsError != null) Text(c.statsError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          Row(
            children: [
              Expanded(child: _MetricCard(label: 'Atividades', value: '${stats.totalAtividades}', icon: Icons.flag_outlined)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: _MetricCard(label: 'Distância', value: formatKm(stats.distanciaTotalKm), icon: Icons.route_outlined)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(child: _MetricCard(label: 'Tempo total', value: formatDuration(stats.tempoTotalMin), icon: Icons.timer_outlined)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: _MetricCard(label: 'Média/atividade', value: formatKm(mediaKm), icon: Icons.trending_up)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _MetricCard(label: 'Velocidade média', value: '${velocidade.toStringAsFixed(1).replaceAll('.', ',')} km/h', icon: Icons.speed),
          const SizedBox(height: AppSpacing.lg),
          Text('Distância nos últimos 6 meses', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          _MonthlyChart(stats: stats),
          const SizedBox(height: AppSpacing.lg),
          Text('Atividades por tipo', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          for (final item in stats.porTipo)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(_iconFor(item.tipo)),
              title: Text(item.tipo.label),
              subtitle: Text('${formatKm(item.distanciaKm)} · ${formatDuration(item.tempoMin)}'),
              trailing: Text('${item.totalAtividades}'),
            ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: AppSpacing.sm),
              Text(value, style: Theme.of(context).textTheme.titleLarge),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      );
}

class _MonthlyChart extends StatelessWidget {
  const _MonthlyChart({required this.stats});
  final ActivityStats stats;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final months = List.generate(6, (i) => DateTime(now.year, now.month - 5 + i, 1));
    final values = <String, double>{};
    for (final item in stats.porMes) {
      values[item.mes] = item.distanciaKm;
    }
    final maxValue = months.fold<double>(0, (m, d) {
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      final v = values[key] ?? 0;
      return v > m ? v : m;
    });
    final maxSafe = maxValue == 0 ? 1.0 : maxValue;
    const labels = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];
    return Column(
      children: [
        for (final month in months)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(width: 42, child: Text(labels[month.month - 1].toUpperCase())),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 12,
                      value: (values['${month.year}-${month.month.toString().padLeft(2, '0')}'] ?? 0) / maxSafe,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  width: 58,
                  child: Text(
                    formatKm(values['${month.year}-${month.month.toString().padLeft(2, '0')}'] ?? 0),
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String _dateLabel(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

IconData _iconFor(TrailType type) => switch (type) {
      TrailType.caminhada => Icons.directions_walk,
      TrailType.bicicleta => Icons.directions_bike,
      TrailType.trail => Icons.terrain,
      TrailType.passeio => Icons.directions,
    };
