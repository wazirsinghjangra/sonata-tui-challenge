import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'core/app_config.dart';
import 'data/api/connections_api_client.dart';
import 'data/repositories/api_trip_repository.dart';
import 'domain/services/route_finder.dart';
import 'presentation/controllers/trip_planner_controller.dart';
import 'presentation/pages/trip_planner_page.dart';
import 'presentation/theme/app_theme.dart';

/// Composition root: the only place concrete implementations are wired
/// together. Everything below depends on abstractions.
void main() {
  final config = AppConfig.fromEnvironment();
  final repository = ApiTripRepository(
    client: ConnectionsApiClient(
      baseUrl: config.apiBaseUrl,
      httpClient: http.Client(),
    ),
  );
  final controller = TripPlannerController(
    repository: repository,
    routeFinder: const DijkstraRouteFinder(),
  );
  runApp(TripPlannerApp(controller: controller));
}

class TripPlannerApp extends StatelessWidget {
  const TripPlannerApp({
    super.key,
    required this.controller,
    this.networkMedia = true,
  });

  final TripPlannerController controller;
  final bool networkMedia;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TUI Trip Planner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: TripPlannerPage(controller: controller, networkMedia: networkMedia),
    );
  }
}
