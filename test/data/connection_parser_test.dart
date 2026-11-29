import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tui_challenge/data/parsers/connection_parser.dart';
import 'package:tui_challenge/domain/entities/geo_point.dart';

Map<String, dynamic> connectionJson({
  Object? from = 'London',
  Object? to = 'Porto',
  Object? price = 50,
  Object? coordinates = const {
    'from': {'lat': 51.5285582, 'long': -0.241681},
    'to': {'lat': 41.1621376, 'long': -8.6569731},
  },
}) =>
    {'from': from, 'to': to, 'price': price, 'coordinates': coordinates};

void main() {
  const parser = ConnectionParser();

  group('ConnectionParser', () {
    test('parses the API payload into connections', () {
      final json = jsonDecode('''
        {"connections": [{
          "from": "London", "to": "Tokyo",
          "coordinates": {
            "from": {"lat": 51.5285582, "long": -0.241681},
            "to": {"lat": 35.652832, "long": 139.839478}
          },
          "price": 220
        }]}
      ''');

      final connections = parser.parse(json);

      expect(connections, hasLength(1));
      final c = connections.single;
      expect(c.from, 'London');
      expect(c.to, 'Tokyo');
      expect(c.price, 220);
      expect(
        c.fromLocation,
        const GeoPoint(latitude: 51.5285582, longitude: -0.241681),
      );
      expect(
        c.toLocation,
        const GeoPoint(latitude: 35.652832, longitude: 139.839478),
      );
    });

    test('returns an empty list for an empty dataset', () {
      expect(parser.parse({'connections': <Object>[]}), isEmpty);
    });

    test('accepts decimal and numeric-string prices', () {
      final result = parser.parse({
        'connections': [
          connectionJson(price: 49.99),
          connectionJson(price: '75'),
        ],
      });

      expect(result.map((c) => c.price), [49.99, 75]);
    });

    test('accepts lng / lon as longitude aliases', () {
      final result = parser.parse({
        'connections': [
          connectionJson(coordinates: {
            'from': {'lat': 1, 'lng': 2},
            'to': {'lat': 3, 'lon': 4},
          }),
        ],
      });

      expect(result.single.fromLocation.longitude, 2);
      expect(result.single.toLocation.longitude, 4);
    });

    test('trims city names', () {
      final result = parser.parse({
        'connections': [connectionJson(from: '  New York ')],
      });

      expect(result.single.from, 'New York');
    });

    test('throws when the root is not an object', () {
      expect(() => parser.parse([]), throwsFormatException);
      expect(() => parser.parse(null), throwsFormatException);
    });

    test('throws when connections is missing', () {
      expect(() => parser.parse({'data': []}), throwsFormatException);
    });

    final invalidCases = <String, Map<String, dynamic>>{
      'missing from': connectionJson(from: null),
      'empty to': connectionJson(to: ''),
      'missing price': connectionJson(price: null),
      'non-numeric price': connectionJson(price: 'cheap'),
      'negative price': connectionJson(price: -10),
      'missing coordinates': connectionJson(coordinates: null),
      'missing latitude': connectionJson(coordinates: {
        'from': {'long': 1},
        'to': {'lat': 1, 'long': 1},
      }),
      'latitude out of range': connectionJson(coordinates: {
        'from': {'lat': 91, 'long': 1},
        'to': {'lat': 1, 'long': 1},
      }),
      'longitude out of range': connectionJson(coordinates: {
        'from': {'lat': 1, 'long': 1},
        'to': {'lat': 1, 'long': 181},
      }),
    };
    invalidCases.forEach((name, json) {
      test('throws a FormatException naming the index for $name', () {
        expect(
          () => parser.parse({
            'connections': [connectionJson(), json],
          }),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              contains('connections[1]'),
            ),
          ),
        );
      });
    });
  });
}
