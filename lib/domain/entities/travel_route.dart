import 'package:collection/collection.dart';

import 'connection.dart';

/// An ordered sequence of connections forming a journey.
class TravelRoute {
  TravelRoute(List<Connection> legs) : legs = List.unmodifiable(legs);

  final List<Connection> legs;

  double get totalPrice => legs.fold(0, (sum, leg) => sum + leg.price);

  int get stops => legs.isEmpty ? 0 : legs.length - 1;

  bool get isDirect => legs.length == 1;

  /// Every city visited in order, including departure and destination.
  List<String> get cities =>
      legs.isEmpty ? const [] : [legs.first.from, ...legs.map((l) => l.to)];

  @override
  bool operator ==(Object other) =>
      other is TravelRoute && const ListEquality<Connection>().equals(other.legs, legs);

  @override
  int get hashCode => const ListEquality<Connection>().hash(legs);

  @override
  String toString() => 'TravelRoute(${cities.join(' -> ')}, $totalPrice)';
}
