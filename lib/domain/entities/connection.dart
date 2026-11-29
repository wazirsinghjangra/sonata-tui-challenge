import 'geo_point.dart';

/// A single directed flight between two cities.
///
/// Connections are directed: `A -> B` does not imply `B -> A`.
class Connection {
  const Connection({
    required this.from,
    required this.to,
    required this.price,
    required this.fromLocation,
    required this.toLocation,
  });

  final String from;
  final String to;

  /// Non-negative ticket price for this leg.
  final double price;

  final GeoPoint fromLocation;
  final GeoPoint toLocation;

  @override
  bool operator ==(Object other) =>
      other is Connection &&
      other.from == from &&
      other.to == to &&
      other.price == price &&
      other.fromLocation == fromLocation &&
      other.toLocation == toLocation;

  @override
  int get hashCode => Object.hash(from, to, price, fromLocation, toLocation);

  @override
  String toString() => 'Connection($from -> $to, $price)';
}
