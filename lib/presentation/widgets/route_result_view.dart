import 'package:material_ui/material_ui.dart';

import '../../domain/entities/connection.dart';
import '../../domain/entities/travel_route.dart';
import '../controllers/trip_planner_state.dart';
import '../formatters.dart';
import '../theme/app_theme.dart';
import 'route_map.dart';
import 'status_views.dart';

/// Renders the [RouteOutcome] with an animated transition between states.
class RouteResultView extends StatelessWidget {
  const RouteResultView({
    super.key,
    required this.outcome,
    this.showMapTiles = true,
  });

  final RouteOutcome outcome;
  final bool showMapTiles;

  @override
  Widget build(BuildContext context) {
    final child = switch (outcome) {
      RouteIncomplete() => const StatusMessage(
          key: ValueKey('incomplete'),
          icon: Icons.travel_explore_rounded,
          title: 'Where would you like to go?',
          message:
              'Pick a departure and a destination. We will find the cheapest '
              'way there, including connecting flights.',
        ),
      SameCitySelected() => StatusMessage(
          key: const ValueKey('same'),
          icon: Icons.sync_alt_rounded,
          title: "You're already there",
          message: 'Departure and destination are the same city. '
              'Choose a different destination.',
          accent: Theme.of(context).colorScheme.tertiary,
        ),
      NoRouteFound() => StatusMessage(
          key: const ValueKey('none'),
          icon: Icons.airplanemode_inactive_rounded,
          title: 'No route found',
          message: 'There is no combination of flights between these cities. '
              'Try another departure or destination.',
          accent: Theme.of(context).colorScheme.tertiary,
        ),
      RouteFound(:final route) => _RouteFoundView(
          key: ValueKey(route),
          route: route,
          showMapTiles: showMapTiles,
        ),
    };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.04), end: Offset.zero)
              .animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _RouteFoundView extends StatelessWidget {
  const _RouteFoundView({
    super.key,
    required this.route,
    required this.showMapTiles,
  });

  final TravelRoute route;
  final bool showMapTiles;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RouteSummaryCard(route: route),
            const SizedBox(height: 16),
            RouteLegsCard(legs: route.legs),
          ],
        );
        final map = SizedBox(
          height: wide ? 460 : 300,
          child: RouteMap(route: route, showTiles: showMapTiles),
        );
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: details),
              const SizedBox(width: 16),
              Expanded(child: map),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [details, const SizedBox(height: 16), map],
        );
      },
    );
  }
}

/// Prominent total price with the journey at a glance.
class RouteSummaryCard extends StatelessWidget {
  const RouteSummaryCard({super.key, required this.route});

  final TravelRoute route;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final distance = route.legs.fold<double>(
      0,
      (sum, leg) => sum + leg.fromLocation.distanceKmTo(leg.toLocation),
    );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.headerGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.savings_outlined, color: Colors.white70, size: 18),
              const SizedBox(width: 6),
              Text(
                'CHEAPEST ROUTE',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: Colors.white70,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              _Chip(label: Formatters.stops(route.stops)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            Formatters.price(route.totalPrice),
            key: const Key('total-price'),
            style: theme.textTheme.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'Total price · ${route.legs.length} '
            '${route.legs.length == 1 ? 'flight' : 'flights'} · '
            '${Formatters.distance(distance)}',
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              for (var i = 0; i < route.cities.length; i++) ...[
                if (i > 0)
                  const Icon(Icons.arrow_forward_rounded,
                      size: 16, color: Colors.white70),
                Text(
                  route.cities[i],
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

/// Ordered list of legs drawn as a vertical timeline.
class RouteLegsCard extends StatelessWidget {
  const RouteLegsCard({super.key, required this.legs});

  final List<Connection> legs;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Itinerary',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < legs.length; i++)
              _LegTile(leg: legs[i], index: i, isLast: i == legs.length - 1),
          ],
        ),
      ),
    );
  }
}

class _LegTile extends StatelessWidget {
  const _LegTile({required this.leg, required this.index, required this.isLast});

  final Connection leg;
  final int index;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final distance = leg.fromLocation.distanceKmTo(leg.toLocation);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: theme.colorScheme.primary,
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: theme.colorScheme.primary.withValues(alpha: 0.2),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${leg.from} → ${leg.to}',
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Flight ${index + 1} · ${Formatters.distance(distance)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    Formatters.price(leg.price),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
