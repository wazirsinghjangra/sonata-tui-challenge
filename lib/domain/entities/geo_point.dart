import 'dart:math' as math;

/// A geographic coordinate expressed in decimal degrees.
class GeoPoint {
  const GeoPoint({required this.latitude, required this.longitude});

  static const _earthRadiusKm = 6371.0088;

  final double latitude;
  final double longitude;

  /// Great-circle distance to [other] in kilometres (haversine formula).
  double distanceKmTo(GeoPoint other) {
    double rad(double deg) => deg * math.pi / 180;
    final dLat = rad(other.latitude - latitude);
    final dLon = rad(other.longitude - longitude);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(latitude)) *
            math.cos(rad(other.latitude)) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * _earthRadiusKm * math.asin(math.min(1, math.sqrt(a)));
  }

  @override
  bool operator ==(Object other) =>
      other is GeoPoint &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => 'GeoPoint($latitude, $longitude)';
}
