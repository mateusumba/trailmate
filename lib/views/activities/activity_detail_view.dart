import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/activities_controller.dart';
import '../../models/activity.dart';
import '../../utils/formatters.dart';

class ActivityDetailView extends StatelessWidget {
  const ActivityDetailView({super.key, required this.activity});
  final Activity activity;

  Future<void> _delete(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar atividade?'),
        content: Text(
          activity.adventureId == null
              ? 'Esta ação não pode ser anulada.'
              : 'Esta atividade está associada a uma aventura. Ao eliminá-la, a aventura continuará com o estado Concluída. Esta ação não pode ser anulada.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !context.mounted) return;
    final result = await context.read<ActivitiesController>().remove(activity.id);
    if (!context.mounted) return;
    if (result.ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? 'Não foi possível eliminar a atividade.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final paceSeconds = activity.distanciaKm <= 0
        ? 0
        : (activity.duracaoMin * 60 / activity.distanciaKm).round();
    final paceMinutes = paceSeconds ~/ 60;
    final paceRemainder = paceSeconds % 60;
    final speed = activity.duracaoMin <= 0 ? 0.0 : activity.distanciaKm / (activity.duracaoMin / 60);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhe da atividade'),
        actions: [
          IconButton(
            tooltip: 'Eliminar atividade',
            onPressed: () => _delete(context),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(activity.percurso.nome, style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text('${activity.percurso.localizacao} · ${activity.percurso.tipo.label}'),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(child: _ValueCard(label: 'Distância', value: formatKm(activity.distanciaKm), icon: Icons.route_outlined)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: _ValueCard(label: 'Duração', value: formatDuration(activity.duracaoMin), icon: Icons.timer_outlined)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _ValueCard(
                  label: 'Ritmo médio',
                  value: '$paceMinutes min ${paceRemainder.toString().padLeft(2, '0')} s/km',
                  icon: Icons.speed,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ValueCard(
                  label: 'Velocidade média',
                  value: '${speed.toStringAsFixed(1).replaceAll('.', ',')} km/h',
                  icon: Icons.trending_up,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: const Text('Data'),
            subtitle: Text('${activity.data.day.toString().padLeft(2, '0')}/${activity.data.month.toString().padLeft(2, '0')}/${activity.data.year}'),
          ),
          if (activity.observacoes != null && activity.observacoes!.trim().isNotEmpty) ...[
            const Divider(),
            Text('Observações', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(activity.observacoes!),
          ],
          if (activity.adventureId != null) ...[
            const SizedBox(height: AppSpacing.md),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Icon(Icons.event_available_outlined),
                    SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text('Atividade associada a uma aventura concluída.')),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: () => _delete(context),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Eliminar atividade'),
          ),
        ],
      ),
    );
  }
}

class _ValueCard extends StatelessWidget {
  const _ValueCard({required this.label, required this.value, required this.icon});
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
