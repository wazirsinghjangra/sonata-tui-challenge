import 'package:flutter_test/flutter_test.dart';
import 'package:tui_challenge/domain/entities/geo_point.dart';

void main() {
  test('distance to itself is zero', () {
    const london = GeoPoint(latitude: 51.5285582, longitude: -0.241681);
    expect(london.distanceKmTo(london), 0);
  });

  test('computes great-circle distance London -> Tokyo', () {
    const london = GeoPoint(latitude: 51.5285582, longitude: -0.241681);
    const tokyo = GeoPoint(latitude: 35.652832, longitude: 139.839478);

    // Reference value ~9,560 km.
    expect(london.distanceKmTo(tokyo), closeTo(9560, 30));
    expect(tokyo.distanceKmTo(london), closeTo(london.distanceKmTo(tokyo), 1e-6));
  });

  test('handles antipodal points', () {
    const a = GeoPoint(latitude: 0, longitude: 0);
    const b = GeoPoint(latitude: 0, longitude: 180);
    expect(a.distanceKmTo(b), closeTo(20015, 5));
  });
}
