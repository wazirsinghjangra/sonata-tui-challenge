import 'package:flutter/foundation.dart';

import '../../domain/entities/city.dart';
import '../../domain/entities/connection.dart';
import '../../domain/entities/trip_data.dart';
import '../../domain/repositories/trip_repository.dart';
import '../api/connections_api_client.dart';
import '../parsers/city_parser.dart';
import '../parsers/connection_parser.dart';

/// [TripRepository] backed by the local Connections API.
///
/// `/connections` is mandatory. `/cities` only enriches cities with images: if
/// it fails, cities are derived from the connections so the planner still
/// works (the carousel falls back to placeholder artwork).
class ApiTripRepository implements TripRepository {
  const ApiTripRepository({
    required this._client,
    this._connectionParser = const ConnectionParser(),
    this._cityParser = const CityParser(),
  });

  final ConnectionsApiClient _client;
  final ConnectionParser _connectionParser;
  final CityParser _cityParser;

  @override
  Future<TripData> loadTripData() async {
    // Both requests run in parallel; /cities never throws (see below).
    final citiesFuture = _loadCities();
    final connections = await _loadConnections();
    final (cities: apiCities, error: citiesError) = await citiesFuture;
    if (citiesError != null) {
      debugPrint('Falling back to cities derived from connections: $citiesError');
    }
    return TripData(
      connections: connections,
      cities: mergeCities(connections, apiCities ?? const []),
    );
  }

  Future<List<Connection>> _loadConnections() async {
    try {
      return _connectionParser.parse(await _client.getConnections());
    } on ApiException catch (error) {
      debugPrint('Loading connections failed: $error');
      throw TripDataException(
        "We couldn't reach the flight server at ${_client.baseUrl}. "
        'Make sure the API is running and reachable from this device, '
        'then try again.',
        cause: error,
      );
    } on FormatException catch (error) {
      throw TripDataException(
        'The flight data we received is malformed: ${error.message}',
        cause: error,
      );
    }
  }

  /// Optional enrichment: failures are returned, not thrown, so they never
  /// block the planner.
  Future<({List<City>? cities, Object? error})> _loadCities() async {
    try {
      final cities = _cityParser.parse(
        await _client.getCities(),
        baseUrl: _client.baseUrl,
      );
      return (cities: cities, error: null);
    } on Exception catch (error) {
      return (cities: null, error: error);
    }
  }

  /// Every city that appears in [connections] (so any of them can be
  /// selected), enriched with artwork from [apiCities], sorted by name.
  @visibleForTesting
  static List<City> mergeCities(
    List<Connection> connections,
    List<City> apiCities,
  ) {
    final byName = <String, City>{
      for (final connection in connections) ...{
        connection.from: City(name: connection.from),
        connection.to: City(name: connection.to),
      },
    };
    for (final city in apiCities) {
      byName[city.name] = city;
    }
    return byName.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }
}
