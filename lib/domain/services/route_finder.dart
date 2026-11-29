import 'package:collection/collection.dart';

import '../entities/connection.dart';
import '../entities/travel_route.dart';

/// Finds the cheapest route between two cities over a set of connections.
abstract interface class RouteFinder {
  /// Returns the cheapest route from [from] to [to], or `null` when [to] is
  /// unreachable. When [from] equals [to] an empty route is returned.
  TravelRoute? findCheapestRoute({
    required List<Connection> connections,
    required String from,
    required String to,
  });
}

/// Dijkstra's shortest-path algorithm weighted by ticket price.
///
/// * Connections are treated as directed edges.
/// * Ties on total price are broken by preferring fewer legs.
/// * Complexity: O((V + E) log V) time, O(V + E) memory.
///
/// Throws an [ArgumentError] when a connection has a negative price, because
/// Dijkstra's correctness depends on non-negative weights.
class DijkstraRouteFinder implements RouteFinder {
  const DijkstraRouteFinder();

  @override
  TravelRoute? findCheapestRoute({
    required List<Connection> connections,
    required String from,
    required String to,
  }) {
    final graph = _buildGraph(connections);
    if (from == to) return TravelRoute(const []);

    final best = <String, _Cost>{from: _Cost.zero};
    final arrivedVia = <String, Connection>{};
    final settled = <String>{};
    final queue = PriorityQueue<_QueueEntry>(
      (a, b) => a.cost.compareTo(b.cost),
    )..add(_QueueEntry(from, _Cost.zero));

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      // Lazy deletion: skip stale queue entries for already-settled cities.
      if (!settled.add(current.city)) continue;
      if (current.city == to) break;

      for (final leg in graph[current.city] ?? const <Connection>[]) {
        if (settled.contains(leg.to)) continue;
        final candidate = current.cost.extendWith(leg);
        final known = best[leg.to];
        if (known == null || candidate.compareTo(known) < 0) {
          best[leg.to] = candidate;
          arrivedVia[leg.to] = leg;
          queue.add(_QueueEntry(leg.to, candidate));
        }
      }
    }

    if (!arrivedVia.containsKey(to)) return null;
    return TravelRoute(_reconstruct(arrivedVia, from, to));
  }

  Map<String, List<Connection>> _buildGraph(List<Connection> connections) {
    final graph = <String, List<Connection>>{};
    for (final connection in connections) {
      if (connection.price < 0) {
        throw ArgumentError.value(
          connection,
          'connections',
          'Prices must be non-negative',
        );
      }
      graph.putIfAbsent(connection.from, () => []).add(connection);
    }
    return graph;
  }

  List<Connection> _reconstruct(
    Map<String, Connection> arrivedVia,
    String from,
    String to,
  ) {
    final legs = <Connection>[];
    var city = to;
    while (city != from) {
      final leg = arrivedVia[city]!;
      legs.add(leg);
      city = leg.from;
    }
    return legs.reversed.toList();
  }
}

/// Lexicographic cost: total price first, then number of legs.
class _Cost implements Comparable<_Cost> {
  const _Cost(this.price, this.legs);

  static const zero = _Cost(0, 0);

  final double price;
  final int legs;

  _Cost extendWith(Connection leg) => _Cost(price + leg.price, legs + 1);

  @override
  int compareTo(_Cost other) {
    final byPrice = price.compareTo(other.price);
    return byPrice != 0 ? byPrice : legs.compareTo(other.legs);
  }
}

class _QueueEntry {
  const _QueueEntry(this.city, this.cost);

  final String city;
  final _Cost cost;
}
