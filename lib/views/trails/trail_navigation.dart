import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/adventures_controller.dart';
import '../../controllers/favorites_controller.dart';
import '../../controllers/trail_detail_controller.dart';
import '../../models/trail.dart';
import '../../services/trail_service.dart';
import 'trail_detail_view.dart';

/// Abre o detalhe de um percurso. O ecrã de detalhe é uma página nova (fora da árvore do HomeView),
/// por isso passamos-lhe o FavoritesController existente para partilhar o mesmo estado de favoritos.
Future<void> openTrailDetail(BuildContext context, Trail trail) {
  final favorites = context.read<FavoritesController>();
  final adventures = context.read<AdventuresController>();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MultiProvider(
        providers: [
          ChangeNotifierProvider<FavoritesController>.value(value: favorites),
          ChangeNotifierProvider<AdventuresController>.value(value: adventures),
          ChangeNotifierProvider<TrailDetailController>(
            create: (ctx) => TrailDetailController(ctx.read<TrailService>(), trail)..refresh(),
          ),
        ],
        child: const TrailDetailView(),
      ),
    ),
  );
}

/// Adiciona/remove dos favoritos e dá feedback ao utilizador (mensagem de sucesso ou de erro).
Future<void> toggleFavoriteWithFeedback(BuildContext context, Trail trail) async {
  final favorites = context.read<FavoritesController>();
  final messenger = ScaffoldMessenger.of(context);

  final resultado = await favorites.toggle(trail);
  final mensagem = switch (resultado.outcome) {
    FavoriteOutcome.added => 'Adicionado aos favoritos',
    FavoriteOutcome.removed => 'Removido dos favoritos',
    FavoriteOutcome.failed => resultado.message ?? 'Não foi possível atualizar os favoritos.',
    FavoriteOutcome.ignored => null,
  };
  if (mensagem == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(duration: const Duration(seconds: 2), content: Text(mensagem)));
}
