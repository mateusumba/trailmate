import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/activities_controller.dart';
import '../../controllers/activity_form_controller.dart';
import '../../models/activity.dart';
import '../../models/adventure.dart';
import '../../models/trail.dart';
import '../../services/trail_service.dart';
import 'activity_form_view.dart';
import 'history_view.dart';

/// Abre o Histórico. A página nova fica fora da árvore do HomeView,
/// por isso passamos-lhe o ActivitiesController existente (partilham o mesmo estado).
Future<void> openHistory(BuildContext context) {
  final activities = context.read<ActivitiesController>();
  unawaited(activities.load()); // mostra sempre dados recentes ao abrir
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChangeNotifierProvider<ActivitiesController>.value(
        value: activities,
        child: const HistoryView(),
      ),
    ),
  );
}

/// Abre o formulário de registo. Com [adventure] regista a aventura (e marca-a como concluída);
/// com [trail] sugere esse percurso. Devolve a atividade criada ou null se o utilizador sair.
Future<Activity?> openActivityForm(BuildContext context, {Adventure? adventure, Trail? trail}) {
  final activities = context.read<ActivitiesController>();
  return Navigator.of(context).push<Activity?>(
    MaterialPageRoute<Activity?>(
      builder: (_) => MultiProvider(
        providers: [
          ChangeNotifierProvider<ActivitiesController>.value(value: activities),
          ChangeNotifierProvider<ActivityFormController>(
            create: (ctx) {
              final c = ActivityFormController(ctx.read<TrailService>(), activities);
              if (adventure == null) c.loadTrails(); // com aventura o percurso já está definido
              return c;
            },
          ),
        ],
        child: ActivityFormView(adventure: adventure, initialTrail: trail),
      ),
    ),
  );
}