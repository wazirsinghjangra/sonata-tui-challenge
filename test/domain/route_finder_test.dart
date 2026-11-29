import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tui_challenge/domain/entities/connection.dart';
import 'package:tui_challenge/domain/entities/geo_point.dart';
import 'package:tui_challenge/domain/services/route_finder.dart';

const _origin = GeoPoint(latitude: 0, longitude: 0);

Connection leg(String from, String to, num price) => Connection(
      from: from,
      to: to,
      price: price.toDouble(),
      fromLocation: _origin,
      toLocation: _origin,
    );

void main() {
  const finder = DijkstraRouteFinder();

  group('DijkstraRouteFinder', () {
    test('returns the direct connection when it is the cheapest', () {
      final route = finder.findCheapestRoute(
        connections: [leg('A', 'B', 100), leg('A', 'C', 80), leg('C', 'B', 50)],
        from: 'A',
        to: 'B',
      );

      expect(route!.cities, ['A', 'B']);
      expect(route.totalPrice, 100);
      expect(route.isDirect, isTrue);
    });

    test('prefers a cheaper multi-leg route over an expensive direct one', () {
      final route = finder.findCheapestRoute(
        connections: [
          leg('A', 'D', 500),
          leg('A', 'B', 100),
          leg('B', 'C', 100),
          leg('C', 'D', 100),
        ],
        from: 'A',
        to: 'D',
      );

      expect(route!.cities, ['A', 'B', 'C', 'D']);
      expect(route.totalPrice, 300);
      expect(route.stops, 2);
    });

    test('finds a route when no direct connection exists', () {
      final route = finder.findCheapestRoute(
        connections: [leg('A', 'B', 10), leg('B', 'C', 20)],
        from: 'A',
        to: 'C',
      );

      expect(route!.cities, ['A', 'B', 'C']);
      expect(route.totalPrice, 30);
    });

    test('treats connections as directed', () {
      final route = finder.findCheapestRoute(
        connections: [leg('A', 'B', 10)],
        from: 'B',
        to: 'A',
      );

      expect(route, isNull);
    });

    test('returns null when the destination is unreachable', () {
      final route = finder.findCheapestRoute(
        connections: [leg('A', 'B', 10), leg('C', 'D', 10)],
        from: 'A',
        to: 'D',
      );

      expect(route, isNull);
    });

    test('returns null for cities that do not appear in the data', () {
      final connections = [leg('A', 'B', 10)];

      expect(
        finder.findCheapestRoute(connections: connections, from: 'X', to: 'B'),
        isNull,
      );
      expect(
        finder.findCheapestRoute(connections: connections, from: 'A', to: 'X'),
        isNull,
      );
    });

    test('returns an empty route when departure equals destination', () {
      final route = finder.findCheapestRoute(
        connections: [leg('A', 'B', 10)],
        from: 'A',
        to: 'A',
      );

      expect(route!.legs, isEmpty);
      expect(route.totalPrice, 0);
    });

    test('handles an empty dataset', () {
      expect(
        finder.findCheapestRoute(connections: const [], from: 'A', to: 'B'),
        isNull,
      );
    });

    test('picks the cheaper of duplicate connections between two cities', () {
      final route = finder.findCheapestRoute(
        connections: [leg('A', 'B', 90), leg('A', 'B', 40), leg('A', 'B', 70)],
        from: 'A',
        to: 'B',
      );

      expect(route!.totalPrice, 40);
    });

    test('terminates and stays correct on graphs with cycles', () {
      final route = finder.findCheapestRoute(
        connections: [
          leg('A', 'B', 1),
          leg('B', 'A', 1),
          leg('B', 'C', 1),
          leg('C', 'A', 1),
          leg('C', 'D', 5),
        ],
        from: 'A',
        to: 'D',
      );

      expect(route!.cities, ['A', 'B', 'C', 'D']);
      expect(route.totalPrice, 7);
    });

    test('breaks price ties by preferring fewer legs', () {
      final route = finder.findCheapestRoute(
        connections: [leg('A', 'B', 50), leg('B', 'C', 50), leg('A', 'C', 100)],
        from: 'A',
        to: 'C',
      );

      expect(route!.cities, ['A', 'C']);
    });

    test('supports free (zero-price) legs', () {
      final route = finder.findCheapestRoute(
        connections: [leg('A', 'B', 0), leg('B', 'C', 0), leg('A', 'C', 1)],
        from: 'A',
        to: 'C',
      );

      expect(route!.totalPrice, 0);
    });

    test('supports decimal prices', () {
      final route = finder.findCheapestRoute(
        connections: [leg('A', 'B', 10.25), leg('B', 'C', 9.5), leg('A', 'C', 20)],
        from: 'A',
        to: 'C',
      );

      expect(route!.totalPrice, closeTo(19.75, 1e-9));
    });

    test('rejects negative prices', () {
      expect(
        () => finder.findCheapestRoute(
          connections: [leg('A', 'B', -1)],
          from: 'A',
          to: 'B',
        ),
        throwsArgumentError,
      );
    });

    test('finds the cheapest route in the challenge dataset', () {
      final connections = [
        leg('London', 'Tokyo', 220),
        leg('Tokyo', 'London', 200),
        leg('London', 'Porto', 50),
        leg('Tokyo', 'Sydney', 100),
        leg('Sydney', 'Cape Town', 200),
        leg('Cape Town', 'London', 800),
        leg('London', 'New York', 400),
        leg('New York', 'Los Angeles', 120),
        leg('Los Angeles', 'Tokyo', 150),
      ];

      final toCapeTown = finder.findCheapestRoute(
        connections: connections,
        from: 'London',
        to: 'Cape Town',
      );
      expect(toCapeTown!.cities, ['London', 'Tokyo', 'Sydney', 'Cape Town']);
      expect(toCapeTown.totalPrice, 520);

      final laToPorto = finder.findCheapestRoute(
        connections: connections,
        from: 'Los Angeles',
        to: 'Porto',
      );
      expect(laToPorto!.cities, ['Los Angeles', 'Tokyo', 'London', 'Porto']);
      expect(laToPorto.totalPrice, 400);

      expect(
        finder.findCheapestRoute(
          connections: connections,
          from: 'Porto',
          to: 'London',
        ),
        isNull,
      );
    });

    test('matches an exhaustive search on random graphs', () {
      final random = Random(42);
      for (var iteration = 0; iteration < 300; iteration++) {
        final cityCount = 2 + random.nextInt(6);
        final cities = List.generate(cityCount, (i) => 'C$i');
        final connections = [
          for (var i = 0; i < random.nextInt(cityCount * 3); i++)
            leg(
              cities[random.nextInt(cityCount)],
              cities[random.nextInt(cityCount)],
              random.nextInt(100),
            ),
        ];
        final from = cities[random.nextInt(cityCount)];
        final to = cities[random.nextInt(cityCount)];
        if (from == to) continue;

        final expected = _bruteForceCheapest(connections, from, to);
        final route = finder.findCheapestRoute(
          connections: connections,
          from: from,
          to: to,
        );

        if (expected == null) {
          expect(route, isNull, reason: 'iteration $iteration');
        } else {
          expect(route, isNotNull, reason: 'iteration $iteration');
          expect(route!.totalPrice, expected, reason: 'iteration $iteration');
          expect(route.cities.first, from);
          expect(route.cities.last, to);
          for (var i = 0; i < route.legs.length - 1; i++) {
            expect(route.legs[i].to, route.legs[i + 1].from);
          }
        }
      }
    });
  });
}

/// Enumerates every simple path; only viable for tiny graphs.
double? _bruteForceCheapest(
  List<Connection> connections,
  String from,
  String to,
) {
  double? best;
  void visit(String city, double cost, Set<String> visited) {
    if (city == to) {
      if (best == null || cost < best!) best = cost;
      return;
    }
    for (final c in connections.where((c) => c.from == city)) {
      if (visited.contains(c.to)) continue;
      visit(c.to, cost + c.price, {...visited, c.to});
    }
  }

  visit(from, 0, {from});
  return best;
}
