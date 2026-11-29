import 'dart:async';

import 'package:tui_challenge/domain/entities/city.dart';
import 'package:tui_challenge/domain/entities/connection.dart';
import 'package:tui_challenge/domain/entities/geo_point.dart';
import 'package:tui_challenge/domain/entities/trip_data.dart';
import 'package:tui_challenge/domain/repositories/trip_repository.dart';

const _points = {
  'London': GeoPoint(latitude: 51.5, longitude: -0.24),
  'Porto': GeoPoint(latitude: 41.16, longitude: -8.65),
  'Tokyo': GeoPoint(latitude: 35.65, longitude: 139.83),
  'Sydney': GeoPoint(latitude: -33.86, longitude: 151.2),
};

Connection testLeg(String from, String to, num price) => Connection(
      from: from,
      to: to,
      price: price.toDouble(),
      fromLocation: _points[from] ?? const GeoPoint(latitude: 0, longitude: 0),
      toLocation: _points[to] ?? const GeoPoint(latitude: 0, longitude: 0),
    );

/// London -> Tokyo -> Sydney is cheaper than nothing (no direct flight);
/// Porto is a dead end.
TripData sampleTripData() => TripData(
      connections: [
        testLeg('London', 'Tokyo', 220),
        testLeg('Tokyo', 'London', 200),
        testLeg('London', 'Porto', 50),
        testLeg('Tokyo', 'Sydney', 100),
      ],
      cities: const [
        City(name: 'London'),
        City(name: 'Porto'),
        City(name: 'Sydney'),
        City(name: 'Tokyo'),
      ],
    );

/// Repository whose responses are queued by the test.
class FakeTripRepository implements TripRepository {
  final _responses = <FutureOr<TripData> Function()>[];
  int calls = 0;

  void willReturn(TripData data) => _responses.add(() => data);

  void willThrow(String message) =>
      _responses.add(() => throw TripDataException(message));

  void willComplete(Completer<TripData> completer) =>
      _responses.add(() => completer.future);

  @override
  Future<TripData> loadTripData() async {
    calls++;
    if (_responses.isEmpty) throw StateError('No response queued');
    return _responses.removeAt(0)();
  }
}
