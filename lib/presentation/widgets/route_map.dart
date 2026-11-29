import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/geo_point.dart';
import '../../domain/entities/travel_route.dart';
import '../theme/app_theme.dart';

/// Plots every leg of [route] on an OpenStreetMap base map and fits the
/// camera to the whole journey.
class RouteMap extends StatelessWidget {
  const RouteMap({super.key, required this.route, this.showTiles = true});

  final TravelRoute route;

  /// Disable to skip network tile loading (tests / offline).
  final bool showTiles;

  static LatLng _latLng(GeoPoint p) => LatLng(p.latitude, p.longitude);

  @override
  Widget build(BuildContext context) {
    final stops = <LatLng>[
      _latLng(route.legs.first.fromLocation),
      ...route.legs.map((leg) => _latLng(leg.toLocation)),
    ];
    final names = route.cities;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          FlutterMap(
            // A new key re-fits the camera when the route changes.
            key: ValueKey(route),
            options: MapOptions(
              initialCameraFit: CameraFit.coordinates(
                coordinates: stops,
                padding: const EdgeInsets.fromLTRB(48, 56, 48, 48),
                maxZoom: 6,
              ),
              backgroundColor: const Color(0xFFDDEFFB),
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              if (showTiles)
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.tui_challenge',
                ),
              PolylineLayer(
                polylines: [
                  for (final leg in route.legs)
                    Polyline(
                      points: [
                        _latLng(leg.fromLocation),
                        _latLng(leg.toLocation),
                      ],
                      strokeWidth: 4,
                      color: AppTheme.navy,
                      borderStrokeWidth: 2,
                      borderColor: Colors.white,
                    ),
                ],
              ),
              MarkerLayer(
                markers: [
                  for (var i = 0; i < stops.length; i++)
                    Marker(
                      point: stops[i],
                      width: 120,
                      height: 58,
                      alignment: Alignment.topCenter,
                      child: _StopMarker(
                        label: names[i],
                        index: i,
                        isEndpoint: i == 0 || i == stops.length - 1,
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (showTiles)
            Positioned(
              right: 6,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                color: Colors.white70,
                child: const Text(
                  '© OpenStreetMap contributors',
                  style: TextStyle(fontSize: 10),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StopMarker extends StatelessWidget {
  const _StopMarker({
    required this.label,
    required this.index,
    required this.isEndpoint,
  });

  final String label;
  final int index;
  final bool isEndpoint;

  @override
  Widget build(BuildContext context) {
    final color = isEndpoint ? AppTheme.coral : AppTheme.navy;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 3),
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Text(
            '${index + 1}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
