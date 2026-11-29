import '../../domain/entities/travel_route.dart';
import '../../domain/entities/trip_data.dart';

enum LoadStatus { loading, ready, failure }

/// Result of searching for a route with the current selection.
sealed class RouteOutcome {
  const RouteOutcome();
}

/// Departure and/or destination not chosen yet.
class RouteIncomplete extends RouteOutcome {
  const RouteIncomplete();
}

class SameCitySelected extends RouteOutcome {
  const SameCitySelected();
}

class RouteFound extends RouteOutcome {
  const RouteFound(this.route);
  final TravelRoute route;
}

class NoRouteFound extends RouteOutcome {
  const NoRouteFound();
}

/// Immutable snapshot of the trip planner screen.
class TripPlannerState {
  const TripPlannerState({
    this.status = LoadStatus.loading,
    this.data,
    this.errorMessage,
    this.departure,
    this.destination,
    this.outcome = const RouteIncomplete(),
    this.isRefreshing = false,
  });

  final LoadStatus status;

  /// Last successfully loaded data. Kept during refreshes so the UI does not
  /// flash back to a loading state.
  final TripData? data;
  final String? errorMessage;
  final String? departure;
  final String? destination;
  final RouteOutcome outcome;
  final bool isRefreshing;

  bool get isEmpty => status == LoadStatus.ready && (data?.isEmpty ?? true);
}
