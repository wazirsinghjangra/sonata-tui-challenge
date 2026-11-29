import 'package:flutter/foundation.dart';

import '../../domain/entities/trip_data.dart';
import '../../domain/repositories/trip_repository.dart';
import '../../domain/services/route_finder.dart';
import 'trip_planner_state.dart';

/// Presentation logic for the trip planner.
///
/// Depends only on domain abstractions ([TripRepository], [RouteFinder]) so it
/// can be unit-tested with fakes. The route is recomputed whenever the
/// selection or the data changes.
class TripPlannerController extends ChangeNotifier {
  TripPlannerController({required this._repository, required this._routeFinder});

  final TripRepository _repository;
  final RouteFinder _routeFinder;

  TripPlannerState _state = const TripPlannerState();
  TripPlannerState get state => _state;

  int _loadGeneration = 0;
  bool _disposed = false;

  /// Loads (or reloads) trip data. Existing data stays visible while
  /// refreshing; selections are preserved when their cities still exist.
  Future<void> load() async {
    final generation = ++_loadGeneration;
    final hasData = _state.data != null;
    _emit(
      status: hasData ? _state.status : LoadStatus.loading,
      data: _state.data,
      errorMessage: null,
      departure: _state.departure,
      destination: _state.destination,
      isRefreshing: hasData,
    );

    try {
      final data = await _repository.loadTripData();
      if (generation != _loadGeneration) return;
      final names = data.cityNames.toSet();
      _emit(
        status: LoadStatus.ready,
        data: data,
        departure: names.contains(_state.departure) ? _state.departure : null,
        destination:
            names.contains(_state.destination) ? _state.destination : null,
      );
    } on TripDataException catch (error) {
      if (generation != _loadGeneration) return;
      _emit(
        status: LoadStatus.failure,
        data: _state.data,
        errorMessage: error.message,
        departure: _state.departure,
        destination: _state.destination,
      );
    }
  }

  void selectDeparture(String? city) => _select(city, _state.destination);

  void selectDestination(String? city) => _select(_state.departure, city);

  void swapCities() => _select(_state.destination, _state.departure);

  void clearSelection() => _select(null, null);

  /// Clears a failure shown on top of previously loaded data.
  void dismissError() {
    if (_state.data == null) return;
    _emit(
      status: LoadStatus.ready,
      data: _state.data,
      departure: _state.departure,
      destination: _state.destination,
    );
  }

  void _select(String? departure, String? destination) {
    if (departure == _state.departure && destination == _state.destination) {
      return;
    }
    _emit(
      status: _state.status,
      data: _state.data,
      errorMessage: _state.errorMessage,
      departure: departure,
      destination: destination,
      isRefreshing: _state.isRefreshing,
    );
  }

  void _emit({
    required LoadStatus status,
    required TripData? data,
    String? errorMessage,
    String? departure,
    String? destination,
    bool isRefreshing = false,
  }) {
    _state = TripPlannerState(
      status: status,
      data: data,
      errorMessage: errorMessage,
      departure: departure,
      destination: destination,
      outcome: _computeOutcome(data, departure, destination),
      isRefreshing: isRefreshing,
    );
    if (!_disposed) notifyListeners();
  }

  RouteOutcome _computeOutcome(
    TripData? data,
    String? departure,
    String? destination,
  ) {
    if (data == null || departure == null || destination == null) {
      return const RouteIncomplete();
    }
    if (departure == destination) return const SameCitySelected();
    final route = _routeFinder.findCheapestRoute(
      connections: data.connections,
      from: departure,
      to: destination,
    );
    return route == null ? const NoRouteFound() : RouteFound(route);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
