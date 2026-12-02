import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/activities_controller.dart';
import '../../models/adventure.dart';
import '../../models/activity.dart';
import '../../services/trail_service.dart';
import 'activity_detail_view.dart';
import 'activity_form_view.dart';
import 'activity_history_view.dart';

Future<void> openActivityHistory(BuildContext context) {
  final controller = context.read<ActivitiesController>();
  controller.load();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChangeNotifierProvider<ActivitiesController>.value(
        value: controller,
        child: const ActivityHistoryView(),
      ),
    ),
  );
}

Future<Activity?> openActivityForm(BuildContext context, {Adventure? adventure}) {
  final controller = context.read<ActivitiesController>();
  final trailService = context.read<TrailService>();
  return Navigator.of(context).push<Activity?>(
    MaterialPageRoute<Activity?>(
      builder: (_) => MultiProvider(
        providers: [
          ChangeNotifierProvider<ActivitiesController>.value(value: controller),
          Provider<TrailService>.value(value: trailService),
        ],
        child: ActivityFormView(adventure: adventure),
      ),
    ),
  );
}

Future<void> openActivityDetail(BuildContext context, Activity activity) {
  final controller = context.read<ActivitiesController>();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChangeNotifierProvider<ActivitiesController>.value(
        value: controller,
        child: ActivityDetailView(activity: activity),
      ),
    ),
  );
}
