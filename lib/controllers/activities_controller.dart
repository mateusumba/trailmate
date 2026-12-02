import 'package:flutter/foundation.dart';

import '../models/activity.dart';
import '../models/activity_input.dart';
import '../models/activity_stats.dart';
import '../models/enums.dart';
import '../services/activity_service.dart';
import '../services/api_client.dart';
import 'load_status.dart';

enum ActivityPeriod { todas, esteMes, ultimosTresMeses }

class ActivityResult {
  const ActivityResult.ok([this.activity]) : exception = null;
  const ActivityResult.failed(ApiException this.exception) : activity = null;

  final Activity? activity;
  final ApiException? exception;
  bool get ok => exception == null;
  String? get error => exception?.message;
}

class ActivitiesController extends ChangeNotifier {
  ActivitiesController(this._service, {this.onChanged});

  final ActivityService _service;
  final VoidCallback? onChanged;

  LoadStatus _listStatus = LoadStatus.loading;
  LoadStatus _statsStatus = LoadStatus.loading;
  List<Activity> _activities = const [];
  ActivityStats? _stats;
  String? _listError;
  String? _statsError;
  TrailType? _typeFilter;
  ActivityPeriod _period = ActivityPeriod.todas;
  bool _loadingList = false;
  bool _loadingStats = false;
  bool _disposed = false;
  int _listRequest = 0;
  int _statsRequest = 0;

  LoadStatus get listStatus => _listStatus;
  LoadStatus get statsStatus => _statsStatus;
  List<Activity> get activities => _activities;
  ActivityStats? get stats => _stats;
  String? get listError => _listError;
  String? get statsError => _statsError;
  TrailType? get typeFilter => _typeFilter;
  ActivityPeriod get period => _period;
  bool get isLoading => _loadingList;

  Future<void> load() async {
    await Future.wait([loadActivities(force: true), loadStats(force: true)]);
  }

  Future<void> loadActivities({bool force = false}) async {
    if (_loadingList && !force) return;
    final request = ++_listRequest;
    _loadingList = true;
    _listError = null;
    if (_activities.isEmpty) _listStatus = LoadStatus.loading;
    _notify();

    final (de, ate) = _periodDates();
    try {
      final result = await _service.list(tipo: _typeFilter?.name, de: de, ate: ate);
      if (request != _listRequest) return;
      _activities = result;
      _listStatus = LoadStatus.loaded;
    } on ApiException catch (e) {
      if (request != _listRequest) return;
      _listError = e.message;
      _listStatus = LoadStatus.error;
    } finally {
      if (request == _listRequest) {
        _loadingList = false;
        _notify();
      }
    }
  }

  Future<void> loadStats({bool force = false}) async {
    if (_loadingStats && !force) return;
    final request = ++_statsRequest;
    _loadingStats = true;
    _statsError = null;
    if (_stats == null) _statsStatus = LoadStatus.loading;
    _notify();
    try {
      final result = await _service.stats();
      if (request != _statsRequest) return;
      _stats = result;
      _statsStatus = LoadStatus.loaded;
    } on ApiException catch (e) {
      if (request != _statsRequest) return;
      _statsError = e.message;
      _statsStatus = LoadStatus.error;
    } finally {
      if (request == _statsRequest) {
        _loadingStats = false;
        _notify();
      }
    }
  }

  Future<void> setTypeFilter(TrailType? value) async {
    if (_typeFilter == value) return;
    _typeFilter = value;
    await loadActivities(force: true);
  }

  Future<void> setPeriod(ActivityPeriod value) async {
    if (_period == value) return;
    _period = value;
    await loadActivities(force: true);
  }

  Future<ActivityResult> create(ActivityInput input) async {
    try {
      final activity = await _service.create(input);
      await Future.wait([loadActivities(force: true), loadStats(force: true)]);
      onChanged?.call();
      return ActivityResult.ok(activity);
    } on ApiException catch (e) {
      return ActivityResult.failed(e);
    }
  }

  Future<ActivityResult> remove(int id) async {
    try {
      await _service.delete(id);
      _activities = _activities.where((a) => a.id != id).toList();
      _notify();
      await loadStats(force: true);
      onChanged?.call();
      return const ActivityResult.ok();
    } on ApiException catch (e) {
      return ActivityResult.failed(e);
    }
  }

  (DateTime?, DateTime?) _periodDates() {
    final now = DateTime.now();
    switch (_period) {
      case ActivityPeriod.todas:
        return (null, null);
      case ActivityPeriod.esteMes:
        return (DateTime(now.year, now.month, 1), DateTime(now.year, now.month + 1, 0));
      case ActivityPeriod.ultimosTresMeses:
        return (DateTime(now.year, now.month - 2, 1), DateTime(now.year, now.month + 1, 0));
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
