import 'package:material_ui/material_ui.dart';

import '../../domain/entities/trip_data.dart';
import '../controllers/trip_planner_controller.dart';
import '../controllers/trip_planner_state.dart';
import '../theme/app_theme.dart';
import '../widgets/city_autocomplete_field.dart';
import '../widgets/destination_carousel.dart';
import '../widgets/route_result_view.dart';
import '../widgets/status_views.dart';

/// The single trip-planner screen: carousel, search and results.
class TripPlannerPage extends StatefulWidget {
  const TripPlannerPage({
    super.key,
    required this.controller,
    this.networkMedia = true,
  });

  final TripPlannerController controller;

  /// Load city artwork and map tiles from the network. Disabled in tests.
  final bool networkMedia;

  @override
  State<TripPlannerPage> createState() => _TripPlannerPageState();
}

class _TripPlannerPageState extends State<TripPlannerPage> {
  TripPlannerController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final state = _controller.state;
          return RefreshIndicator(
            onRefresh: _controller.load,
            edgeOffset: 120,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                _Header(isRefreshing: state.isRefreshing),
                ..._body(state),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _body(TripPlannerState state) {
    final data = state.data;
    if (data == null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: state.status == LoadStatus.failure
                ? ErrorView(
                    message: state.errorMessage ?? 'Unknown error',
                    onRetry: _controller.load,
                  )
                : const LoadingView(),
          ),
        ),
      ];
    }
    if (data.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: EmptyDataView(onRetry: _controller.load)),
        ),
      ];
    }
    return [
      if (state.status == LoadStatus.failure)
        _Constrained(
          child: _RefreshErrorBanner(
            message: state.errorMessage ?? 'Refresh failed',
            onRetry: _controller.load,
            onDismiss: _controller.dismissError,
          ),
        ),
      const _Constrained(child: _SectionTitle('Explore destinations')),
      SliverToBoxAdapter(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: DestinationCarousel(
              cities: data.cities,
              selected: state.destination,
              onSelected: _controller.selectDestination,
              networkImages: widget.networkMedia,
            ),
          ),
        ),
      ),
      const _Constrained(child: _SectionTitle('Plan your trip')),
      _Constrained(child: _SearchCard(data: data, state: state, controller: _controller)),
      _Constrained(
        child: Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 32),
          child: RouteResultView(
            outcome: state.outcome,
            showMapTiles: widget.networkMedia,
          ),
        ),
      ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.isRefreshing});

  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SliverAppBar(
      pinned: true,
      expandedHeight: 168,
      backgroundColor: AppTheme.navy,
      foregroundColor: Colors.white,
      title: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flight_rounded),
          SizedBox(width: 8),
          Text('Trip Planner', style: TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
      bottom: isRefreshing
          ? const PreferredSize(
              preferredSize: Size.fromHeight(3),
              child: LinearProgressIndicator(minHeight: 3),
            )
          : null,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
          child: Stack(
            children: [
              Positioned(
                right: -24,
                top: 24,
                child: Icon(
                  Icons.public_rounded,
                  size: 170,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Where to next?',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Find the cheapest way to fly between our destinations.',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Centres content with a comfortable max width and side padding.
class _Constrained extends StatelessWidget {
  const _Constrained({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleLarge
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _SearchCard extends StatelessWidget {
  const _SearchCard({
    required this.data,
    required this.state,
    required this.controller,
  });

  final TripData data;
  final TripPlannerState state;
  final TripPlannerController controller;

  @override
  Widget build(BuildContext context) {
    final cities = data.cityNames;
    final departure = CityAutocompleteField(
      key: const Key('departure-field'),
      label: 'From',
      icon: Icons.flight_takeoff_rounded,
      cities: cities,
      value: state.departure,
      onChanged: controller.selectDeparture,
    );
    final destination = CityAutocompleteField(
      key: const Key('destination-field'),
      label: 'To',
      icon: Icons.flight_land_rounded,
      cities: cities,
      value: state.destination,
      onChanged: controller.selectDestination,
    );
    final swap = IconButton.filledTonal(
      key: const Key('swap-button'),
      tooltip: 'Swap departure and destination',
      onPressed: controller.swapCities,
      icon: const Icon(Icons.swap_vert_rounded),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 640) {
              return Row(
                children: [
                  Expanded(child: departure),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: RotatedBox(quarterTurns: 1, child: swap),
                  ),
                  Expanded(child: destination),
                ],
              );
            }
            return Row(
              children: [
                Expanded(
                  child: Column(
                    children: [departure, const SizedBox(height: 12), destination],
                  ),
                ),
                const SizedBox(width: 8),
                swap,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RefreshErrorBanner extends StatelessWidget {
  const _RefreshErrorBanner({
    required this.message,
    required this.onRetry,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Card(
        color: scheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Icon(Icons.wifi_off_rounded, color: scheme.onErrorContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: scheme.onErrorContainer),
                ),
              ),
              TextButton(onPressed: onRetry, child: const Text('Retry')),
              IconButton(
                tooltip: 'Dismiss',
                onPressed: onDismiss,
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
