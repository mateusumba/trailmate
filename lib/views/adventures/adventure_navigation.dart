import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/adventure_detail_controller.dart';
import '../../controllers/adventure_form_controller.dart';
import '../../controllers/adventures_controller.dart';
import '../../models/adventure.dart';
import '../../models/trail.dart';
import '../../services/adventure_service.dart';
import '../../services/trail_service.dart';
import 'adventure_detail_view.dart';
import 'adventure_form_view.dart';
import '../../controllers/activities_controller.dart';

/// Abre o detalhe de uma aventura. As páginas novas ficam fora da árvore do HomeView,
/// por isso passamos-lhes o AdventuresController existente (partilham o mesmo estado).
Future<void> openAdventureDetail(BuildContext context, Adventure adventure) {
  final adventures = context.read<AdventuresController>();
  final activities = context.read<ActivitiesController>();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MultiProvider(
        providers: [
          ChangeNotifierProvider<AdventuresController>.value(value: adventures),
          ChangeNotifierProvider<AdventureDetailController>(
            create: (ctx) => AdventureDetailController(ctx.read<AdventureService>(), adventures, adventure)..refresh(),
          ),
        ],
        child: const AdventureDetailView(),
      ),
    ),
  );
}

/// Abre o formulário. Sem [adventure] cria uma nova (opcionalmente com [trail] já escolhido);
/// com [adventure] edita-a. Devolve a aventura guardada ou null se o utilizador sair.
Future<Adventure?> openAdventureForm(BuildContext context, {Adventure? adventure, Trail? trail}) {
  final adventures = context.read<AdventuresController>();
  return Navigator.of(context).push<Adventure?>(
    MaterialPageRoute<Adventure?>(
      builder: (_) => MultiProvider(
        providers: [
          ChangeNotifierProvider<AdventuresController>.value(value: adventures),
          ChangeNotifierProvider<AdventureFormController>(
            create: (ctx) => AdventureFormController(ctx.read<TrailService>(), adventures, editing: adventure)..loadTrails(),
          ),
        ],
        child: AdventureFormView(editing: adventure, initialTrail: trail),
      ),
    ),
  );
}
