import 'package:flutter/material.dart';

import '../../controllers/navigation_controller.dart';

/// Etiqueta e ícones de cada secção da navegação inferior.
extension AppTabUi on AppTab {
  String get label => switch (this) {
        AppTab.inicio => 'Início',
        AppTab.explorar => 'Explorar',
        AppTab.agenda => 'Agenda',
        AppTab.favoritos => 'Favoritos',
        AppTab.perfil => 'Perfil',
      };

  IconData get icon => switch (this) {
        AppTab.inicio => Icons.home_outlined,
        AppTab.explorar => Icons.explore_outlined,
        AppTab.agenda => Icons.calendar_month_outlined,
        AppTab.favoritos => Icons.favorite_border,
        AppTab.perfil => Icons.person_outline,
      };

  IconData get selectedIcon => switch (this) {
        AppTab.inicio => Icons.home,
        AppTab.explorar => Icons.explore,
        AppTab.agenda => Icons.calendar_month,
        AppTab.favoritos => Icons.favorite,
        AppTab.perfil => Icons.person,
      };
}
