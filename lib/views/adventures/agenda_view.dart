import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/adventures_controller.dart';
import '../../controllers/load_status.dart';
import '../../models/adventure.dart';
import '../../utils/formatters.dart';
import '../../widgets/adventure_card.dart';
import '../../widgets/state_views.dart';
import 'adventure_navigation.dart';

/// VIEW: separador Agenda. Mostra as aventuras do utilizador (a API só devolve as dele),
/// agrupadas por dia, com filtro por estado, e permite abrir o detalhe ou criar uma nova.
class AgendaView extends StatefulWidget {
  const AgendaView({super.key});

  @override
  State<AgendaView> createState() => _AgendaViewState();
}

class _AgendaViewState extends State<AgendaView> {
  @override
  void initState() {
    super.initState();
    // Só pede a agenda quando o separador é aberto pela primeira vez.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AdventuresController>().ensureLoaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AdventuresController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda'),
        actions: [
          IconButton(
            tooltip: 'Atualizar agenda',
            icon: const Icon(Icons.refresh),
            onPressed: c.isRefreshing ? null : c.load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new_adventure'),
        onPressed: () => openAdventureForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Nova aventura'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                for (final f in AgendaFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: FilterChip(
                      label: Text(f.label),
                      selected: c.filtro == f,
                      onSelected: (_) => c.setFilter(f),
                    ),
                  ),
              ],
            ),
          ),
          if (c.isRefreshing && c.status == LoadStatus.loaded) const LinearProgressIndicator(minHeight: 3),
          Expanded(child: _corpo(context, c)),
        ],
      ),
    );
  }

  Widget _corpo(BuildContext context, AdventuresController c) {
    switch (c.status) {
      case LoadStatus.loading:
        return const LoadingView(message: 'A carregar aventuras…');
      case LoadStatus.error:
        return ErrorView(message: c.error ?? 'Erro desconhecido.', onRetry: c.load);
      case LoadStatus.loaded:
        break;
    }

    if (c.adventures.isEmpty) {
      final (titulo, mensagem) = switch (c.filtro) {
        AgendaFilter.planeadas => ('Sem aventuras planeadas', 'Escolhe um percurso e agenda a tua próxima saída.'),
        AgendaFilter.concluidas => ('Sem aventuras concluídas', 'As aventuras que completares aparecem aqui.'),
        AgendaFilter.canceladas => ('Sem aventuras canceladas', 'Não cancelaste nenhuma aventura.'),
        AgendaFilter.todas => ('Ainda não tens aventuras', 'Planeia a primeira e convida quem vai contigo.'),
      };
      return EmptyView(
        icon: Icons.event_available_outlined,
        title: titulo,
        message: mensagem,
        action: FilledButton(
          key: const Key('empty_new_adventure'),
          onPressed: () => openAdventureForm(context),
          child: const Text('Planear aventura'),
        ),
      );
    }

    // Agrupa por dia: [dia, aventura, aventura, dia, aventura, ...]
    final itens = <Object>[];
    DateTime? ultimo;
    for (final a in c.adventures) {
      final dia = DateTime(a.dataHora.year, a.dataHora.month, a.dataHora.day);
      if (ultimo != dia) {
        itens.add(dia);
        ultimo = dia;
      }
      itens.add(a);
    }

    return RefreshIndicator(
      onRefresh: c.load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, 96),
        itemCount: itens.length,
        itemBuilder: (context, index) {
          final item = itens[index];
          final Widget conteudo;
          if (item is DateTime) {
            conteudo = Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
              child: Text(formatDayHeader(item), style: Theme.of(context).textTheme.titleMedium),
            );
          } else {
            final a = item as Adventure;
            conteudo = Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AdventureCard(adventure: a, showLocation: true, onTap: () => openAdventureDetail(context, a)),
            );
          }
          return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: conteudo));
        },
      ),
    );
  }
}
