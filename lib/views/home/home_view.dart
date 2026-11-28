import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/dashboard_controller.dart';
import '../../controllers/favorites_controller.dart';
import '../../controllers/navigation_controller.dart';
import '../../controllers/trails_controller.dart';
import '../../services/dashboard_service.dart';
import '../../services/favorite_service.dart';
import '../../services/trail_service.dart';
import '../dashboard/dashboard_view.dart';
import '../favorites/favorites_view.dart';
import '../profile/profile_view.dart';
import '../shared/section_placeholder_view.dart';
import '../trails/explore_view.dart';
import 'app_tab_ui.dart';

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
        ChangeNotifierProvider<TrailsController>(
          create: (ctx) => TrailsController(ctx.read<TrailService>())..load(),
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
        AppTab.agenda => const SectionPlaceholderView(
            title: 'Agenda',
            icon: Icons.calendar_month_outlined,
            message: 'A agenda de aventuras estará disponível em breve.',
          ),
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
