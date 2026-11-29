import 'city.dart';
import 'connection.dart';

/// Everything the trip planner needs, loaded in one go.
class TripData {
  TripData({required List<Connection> connections, required List<City> cities})
      : connections = List.unmodifiable(connections),
        cities = List.unmodifiable(cities);

  final List<Connection> connections;

  /// All selectable cities, sorted by name.
  final List<City> cities;

  bool get isEmpty => connections.isEmpty;

  List<String> get cityNames => cities.map((c) => c.name).toList();
}
