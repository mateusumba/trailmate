import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/adventures_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/favorites_controller.dart';
import '../../controllers/navigation_controller.dart';
import '../../controllers/trails_controller.dart';
import '../../services/adventure_service.dart';
import '../../services/dashboard_service.dart';
import '../../services/favorite_service.dart';
import '../../services/trail_service.dart';
import '../adventures/agenda_view.dart';
import '../dashboard/dashboard_view.dart';
import '../favorites/favorites_view.dart';
import '../profile/profile_view.dart';
import '../trails/explore_view.dart';
import 'app_tab_ui.dart';
import '../../controllers/activities_controller.dart';
import '../../services/activity_service.dart';

/// Estrutura principal da área autenticada: barra de navegação inferior + secções.
/// Os controllers das secções são criados aqui, por isso desaparecem ao terminar a sessão
/// (nunca se vêem dados de um utilizador anterior). São criados só quando a secção é aberta.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<NavigationController>(create: (_) => NavigationController()),
        ChangeNotifierProvider<DashboardController>(
          create: (ctx) => DashboardController(ctx.read<DashboardService>())..load(),
        ),
        // Ao criar/editar/cancelar/eliminar uma aventura, o Início volta a pedir os seus dados (uma vez).
        ChangeNotifierProvider<AdventuresController>(
          create: (ctx) => AdventuresController(
            ctx.read<AdventureService>(),
            onChanged: () => ctx.read<DashboardController>().load(),
          ),
        ),
                // Registar/eliminar uma atividade altera a Agenda (aventura concluída) e os totais do Início.
        ChangeNotifierProvider<ActivitiesController>(
          create: (ctx) => ActivitiesController(
            ctx.read<ActivityService>(),
            onChanged: () {
              ctx.read<AdventuresController>().load();
              ctx.read<DashboardController>().load();
            },
          ),
        ),
        ChangeNotifierProvider<TrailsController>(
          create: (ctx) => TrailsController(
            ctx.read<TrailService>(),
            // Ao criar/editar/eliminar um percurso, o Início e os Favoritos voltam a pedir os seus dados.
            onChanged: () {
              ctx.read<DashboardController>().load();
              ctx.read<FavoritesController>().load();
            },
          )..load(),
        ),
        ChangeNotifierProvider<FavoritesController>(
          create: (ctx) => FavoritesController(ctx.read<FavoriteService>())..load(),
        ),
      ],
      child: const _HomeShell(),
    );
  }
}

class _HomeShell extends StatelessWidget {
  const _HomeShell();

  Widget _secao(AppTab tab) => switch (tab) {
        AppTab.inicio => const DashboardView(),
        AppTab.explorar => const ExploreView(),
        AppTab.agenda => const AgendaView(),
        AppTab.favoritos => const FavoritesView(),
        AppTab.perfil => const ProfileView(),
      };

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavigationController>();

    // Botão "voltar" (Android): fora do Início volta primeiro ao Início; no Início sai da app.
    return PopScope(
      canPop: nav.atual == AppTab.inicio,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) nav.select(AppTab.inicio);
      },
      child: Scaffold(
        // IndexedStack mantém o estado de cada secção ao alternar entre elas.
        body: IndexedStack(
          index: nav.atual.index,
          children: [
            for (final tab in AppTab.values) nav.foiVisitada(tab) ? _secao(tab) : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: nav.atual.index,
          onDestinationSelected: (i) => nav.select(AppTab.values[i]),
          destinations: [
            for (final tab in AppTab.values)
              NavigationDestination(icon: Icon(tab.icon), selectedIcon: Icon(tab.selectedIcon), label: tab.label),
          ],
        ),
      ),
    );
  }
}
