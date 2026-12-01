import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/favorites_controller.dart';
import '../../controllers/load_status.dart';
import '../../controllers/trails_controller.dart';
import '../../models/enums.dart';
import '../../utils/ui_extensions.dart';
import '../../widgets/state_views.dart';
import '../../widgets/trail_card.dart';
import 'trail_navigation.dart';

/// VIEW: separador Explorar. Pesquisa (com pequena espera enquanto se escreve), filtros por tipo
/// e dificuldade, e a lista de percursos devolvida pela API.
class ExploreView extends StatefulWidget {
  const ExploreView({super.key});

  @override
  State<ExploreView> createState() => _ExploreViewState();
}

class _ExploreViewState extends State<ExploreView> {
  final _pesquisa = TextEditingController();
  Timer? _espera;

  @override
  void dispose() {
    _espera?.cancel();
    _pesquisa.dispose();
    super.dispose();
  }

  void _aoEscrever(String texto) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 400), () {
      if (mounted) context.read<TrailsController>().setQuery(texto);
    });
  }

  void _limparPesquisa() {
    _espera?.cancel();
    _pesquisa.clear();
    context.read<TrailsController>().setQuery('');
  }

  void _limparTudo() {
    _espera?.cancel();
    _pesquisa.clear();
    context.read<TrailsController>().clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<TrailsController>();
    final favoritos = context.watch<FavoritesController>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Explorar')),
            floatingActionButton: FloatingActionButton.extended(
        heroTag: null, // evita conflito com o botão da Agenda (há vários botões flutuantes na mesma app)
        key: const Key('new_trail'),
        onPressed: () => openTrailForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Novo percurso'),
      ),
      body: Column(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const .fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
                child: TextField(
                  key: const Key('search_field'),
                  controller: _pesquisa,
                  textInputAction: TextInputAction.search,
                  onChanged: _aoEscrever,
                  onSubmitted: (texto) {
                    _espera?.cancel();
                    context.read<TrailsController>().setQuery(texto);
                  },
                  decoration: InputDecoration(
                    hintText: 'Pesquisar percursos',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _pesquisa,
                      builder: (context, value, child) => value.text.isEmpty
                          ? const SizedBox.shrink()
                          : IconButton(
                              tooltip: 'Limpar pesquisa',
                              icon: const Icon(Icons.close),
                              onPressed: _limparPesquisa,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 88),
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
                Container(
                  width: 1,
                  margin: const EdgeInsets.symmEdgeInsetsetric(vertical: 12, horizontal: AppSpacing.xs),
                  color: scheme.outlineVariant,
                ),
                for (final d in Difficulty.values)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.xs, right: AppSpacing.sm),
                    child: FilterChip(
                      label: Text(d.label),
                      selected: c.dificuldade == d,
                      onSelected: (_) => c.toggleDificuldade(d),
                    ),
                  ),
              ],
            ),
          ),
          if (c.isRefreshing && c.status == LoadStatus.loaded) const LinearProgressIndicator(minHeight: 3),
          Expanded(child: _corpo(context, c, favoritos)),
        ],
      ),
    );
  }

  Widget _corpo(BuildContext context, TrailsController c, FavoritesController favoritos) {
    switch (c.status) {
      case LoadStatus.loading:
        return const LoadingView(message: 'A carregar percursos…');
      case LoadStatus.error:
        return ErrorView(message: c.error ?? 'Erro desconhecido.', onRetry: c.load);
      case LoadStatus.loaded:
        break;
    }

    if (c.trails.isEmpty) {
      return c.hasFilters
          ? EmptyView(
              icon: Icons.search_off,
              title: 'Nenhum percurso encontrado',
              message: 'Tenta outra pesquisa ou remove alguns filtros.',
              action: OutlinedButton(onPressed: _limparTudo, child: const Text('Limpar filtros')),
            )
          : const EmptyView(
              icon: Icons.landscape_outlined,
              title: 'Ainda não há percursos',
              message: 'Quando forem criados percursos, aparecem aqui.',
            );
    }

    final n = c.trails.length;
    return RefreshIndicator(
      onRefresh: c.load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.lg),
        itemCount: n + 1,
        separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.sm + 4),
        itemBuilder: (context, index) {
          Widget conteudo;
          if (index == 0) {
            conteudo = Row(
              children: [
                Expanded(child: Text(n == 1 ? '1 percurso' : '$n percursos', style: Theme.of(context).textTheme.titleMedium)),
                if (c.hasFilters) TextButton(onPressed: _limparTudo, child: const Text('Limpar filtros')),
              ],
            );
          } else {
            final trail = c.trails[index - 1];
            conteudo = TrailCard(
              trail: trail,
              isFavorite: favoritos.isFavorite(trail),
              favoriteBusy: favoritos.isBusy(trail.id),
              onTap: () => openTrailDetail(context, trail),
              onToggleFavorite: () => toggleFavoriteWithFeedback(context, trail),
            );
          }
          return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: conteudo));
        },
      ),
    );
  }
}
