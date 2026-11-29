import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tui_challenge/data/api/connections_api_client.dart';
import 'package:tui_challenge/data/repositories/api_trip_repository.dart';
import 'package:tui_challenge/domain/repositories/trip_repository.dart';

const _connectionsBody = '''
{"connections": [
  {"from": "London", "to": "Porto", "price": 50,
   "coordinates": {"from": {"lat": 51.5, "long": -0.2}, "to": {"lat": 41.1, "long": -8.6}}},
  {"from": "Berlin", "to": "London", "price": 80,
   "coordinates": {"from": {"lat": 52.5, "long": 13.4}, "to": {"lat": 51.5, "long": -0.2}}}
]}
''';

const _citiesBody = '''
{"cities": [
  {"name": "London", "imageUrl": "/assets/cities/london.svg"},
  {"name": "Porto", "imageUrl": "/assets/cities/porto.svg"}
]}
''';

ApiTripRepository repositoryWith(MockClientHandler handler) =>
    ApiTripRepository(
      client: ConnectionsApiClient(
        baseUrl: Uri.parse('http://test:8000'),
        httpClient: MockClient(handler),
      ),
    );

void main() {
  group('ApiTripRepository', () {
    test('loads connections and merges city artwork', () async {
      final requested = <String>[];
      final repository = repositoryWith((request) async {
        requested.add(request.url.toString());
        return switch (request.url.path) {
          '/connections' => http.Response(_connectionsBody, 200),
          '/cities' => http.Response(_citiesBody, 200),
          _ => http.Response('', 404),
        };
      });

      final data = await repository.loadTripData();

      expect(requested, containsAll(['http://test:8000/connections', 'http://test:8000/cities']));
      expect(data.connections, hasLength(2));
      // Berlin has no artwork entry but must still be selectable.
      expect(data.cityNames, ['Berlin', 'London', 'Porto']);
      expect(data.cities.first.imageUrl, isNull);
      expect(
        data.cities[1].imageUrl,
        Uri.parse('http://test:8000/assets/cities/london.svg'),
      );
    });

    test('falls back to connection cities when /cities fails', () async {
      final repository = repositoryWith((request) async {
        return request.url.path == '/connections'
            ? http.Response(_connectionsBody, 200)
            : http.Response('boom', 500);
      });

      final data = await repository.loadTripData();

      expect(data.cityNames, ['Berlin', 'London', 'Porto']);
      expect(data.cities.every((c) => c.imageUrl == null), isTrue);
    });

    test('decodes UTF-8 city names', () async {
      final body = utf8.encode('''
        {"connections": [{"from": "Zürich", "to": "São Paulo", "price": 1,
          "coordinates": {"from": {"lat": 1, "long": 1}, "to": {"lat": 2, "long": 2}}}]}
      ''');
      final repository = repositoryWith((request) async {
        return request.url.path == '/connections'
            ? http.Response.bytes(body, 200)
            : http.Response('', 404);
      });

      final data = await repository.loadTripData();

      expect(data.cityNames, ['São Paulo', 'Zürich']);
    });

    test('throws TripDataException on HTTP errors', () async {
      final repository = repositoryWith((_) async => http.Response('', 503));

      expect(repository.loadTripData(), throwsA(isA<TripDataException>()));
    });

    test('throws TripDataException when the server is unreachable', () async {
      final repository = repositoryWith(
        (_) async => throw const SocketException('Connection refused'),
      );

      expect(repository.loadTripData(), throwsA(isA<TripDataException>()));
    });

    test('throws TripDataException on invalid JSON', () async {
      final repository = repositoryWith((_) async => http.Response('<html>', 200));

      expect(repository.loadTripData(), throwsA(isA<TripDataException>()));
    });

    test('throws TripDataException on malformed connections', () async {
      final repository = repositoryWith(
        (_) async => http.Response('{"connections": [{"from": "A"}]}', 200),
      );

      expect(
        repository.loadTripData(),
        throwsA(
          isA<TripDataException>().having(
            (e) => e.message,
            'message',
            contains('malformed'),
          ),
        ),
      );
    });
  });
}
