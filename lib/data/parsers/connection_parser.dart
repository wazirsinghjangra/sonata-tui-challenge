import '../../domain/entities/connection.dart';
import '../../domain/entities/geo_point.dart';

/// Parses the `GET /connections` payload into domain [Connection]s.
///
/// Parsing is strict: a malformed entry throws a [FormatException] naming the
/// offending index, rather than silently dropping data that could make the
/// "cheapest" route wrong.
class ConnectionParser {
  const ConnectionParser();

  List<Connection> parse(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Expected a JSON object at the root.');
    }
    final list = json['connections'];
    if (list is! List) {
      throw const FormatException("Expected a 'connections' array.");
    }
    return [
      for (var i = 0; i < list.length; i++) _parseConnection(list[i], i),
    ];
  }

  Connection _parseConnection(Object? json, int index) {
    String where(String field) => 'connections[$index].$field';

    if (json is! Map<String, dynamic>) {
      throw FormatException('Expected an object at connections[$index].');
    }
    final from = _requireString(json['from'], where('from'));
    final to = _requireString(json['to'], where('to'));
    final price = _requireNumber(json['price'], where('price'));
    if (price < 0) {
      throw FormatException('${where('price')} must not be negative.');
    }
    final coordinates = json['coordinates'];
    if (coordinates is! Map<String, dynamic>) {
      throw FormatException('Expected an object at ${where('coordinates')}.');
    }
    return Connection(
      from: from,
      to: to,
      price: price,
      fromLocation:
          _parsePoint(coordinates['from'], where('coordinates.from')),
      toLocation: _parsePoint(coordinates['to'], where('coordinates.to')),
    );
  }

  GeoPoint _parsePoint(Object? json, String path) {
    if (json is! Map<String, dynamic>) {
      throw FormatException('Expected an object at $path.');
    }
    final latitude = _requireNumber(json['lat'], '$path.lat');
    final longitude = _requireNumber(
      json['long'] ?? json['lng'] ?? json['lon'],
      '$path.long',
    );
    if (latitude < -90 || latitude > 90) {
      throw FormatException('$path.lat is out of range: $latitude');
    }
    if (longitude < -180 || longitude > 180) {
      throw FormatException('$path.long is out of range: $longitude');
    }
    return GeoPoint(latitude: latitude, longitude: longitude);
  }

  String _requireString(Object? value, String path) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    throw FormatException('Expected a non-empty string at $path.');
  }

  double _requireNumber(Object? value, String path) {
    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('Expected a number at $path.');
  }
}
