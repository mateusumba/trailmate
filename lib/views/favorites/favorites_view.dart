import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/favorites_controller.dart';
import '../../controllers/load_status.dart';
import '../../controllers/navigation_controller.dart';
import '../../widgets/state_views.dart';
import '../../widgets/trail_card.dart';
import '../trails/trail_navigation.dart';

/// VIEW: separador Favoritos. Lista os percursos guardados pelo utilizador autenticado
/// (GET /favorites) e permite removê-los ou abrir o detalhe.
class FavoritesView extends StatelessWidget {
  const FavoritesView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<FavoritesController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Favoritos')),
      body: switch (c.status) {
        LoadStatus.loading => const LoadingView(message: 'A carregar favoritos…'),
        LoadStatus.error => ErrorView(message: c.error ?? 'Erro desconhecido.', onRetry: c.load),
        LoadStatus.loaded => c.favorites.isEmpty
            ? EmptyView(
                icon: Icons.favorite_border,
                title: 'Ainda não tens favoritos',
                message: 'Guarda percursos com o coração para os encontrares aqui.',
                action: OutlinedButton(
                  onPressed: () => context.read<NavigationController>().select(AppTab.explorar),
                  child: const Text('Ver percursos'),
                ),
              )
            : RefreshIndicator(
                onRefresh: c.load,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: c.favorites.length,
                  separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.sm + 4),
                  itemBuilder: (context, index) {
                    final trail = c.favorites[index];
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: TrailCard(
                          trail: trail,
                          isFavorite: c.isFavorite(trail),
                          favoriteBusy: c.isBusy(trail.id),
                          onTap: () => openTrailDetail(context, trail),
                          onToggleFavorite: () => toggleFavoriteWithFeedback(context, trail),
                        ),
                      ),
                    );
                  },
                ),
              ),
      },
    );
  }
}
