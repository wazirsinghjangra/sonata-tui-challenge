import 'package:material_ui/material_ui.dart';

import '../../domain/entities/city.dart';
import 'city_image.dart';

/// Horizontally swipeable cards for every destination. Tapping a card
/// selects it as the route destination.
class DestinationCarousel extends StatefulWidget {
  const DestinationCarousel({
    super.key,
    required this.cities,
    required this.selected,
    required this.onSelected,
    this.networkImages = true,
  });

  final List<City> cities;
  final String? selected;
  final ValueChanged<String> onSelected;
  final bool networkImages;

  @override
  State<DestinationCarousel> createState() => _DestinationCarouselState();
}

class _DestinationCarouselState extends State<DestinationCarousel> {
  late final PageController _controller;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _page = _indexOf(widget.selected) ?? 0;
    _controller = PageController(viewportFraction: 0.8, initialPage: _page);
  }

  @override
  void didUpdateWidget(DestinationCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep the carousel in sync when the destination is chosen elsewhere.
    final index = _indexOf(widget.selected);
    if (widget.selected != oldWidget.selected &&
        index != null &&
        index != _page &&
        _controller.hasClients) {
      _controller.animateToPage(
        index,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  int? _indexOf(String? name) {
    final index = widget.cities.indexWhere((c) => c.name == name);
    return index < 0 ? null : index;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 230,
          child: PageView.builder(
            key: const Key('destination-carousel'),
            controller: _controller,
            itemCount: widget.cities.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) {
              final city = widget.cities[index];
              return AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  var delta = (index - _page).toDouble();
                  if (_controller.hasClients &&
                      _controller.position.haveDimensions) {
                    delta = (_controller.page ?? _page.toDouble()) - index;
                  }
                  final scale = (1 - delta.abs() * 0.08).clamp(0.88, 1.0);
                  return Transform.scale(scale: scale, child: child);
                },
                child: _DestinationCard(
                  city: city,
                  isSelected: city.name == widget.selected,
                  networkImage: widget.networkImages,
                  onTap: () => widget.onSelected(city.name),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        _PageIndicator(count: widget.cities.length, current: _page),
      ],
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({
    required this.city,
    required this.isSelected,
    required this.networkImage,
    required this.onTap,
  });

  final City city;
  final bool isSelected;
  final bool networkImage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? theme.colorScheme.secondary : Colors.transparent,
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.primary.withValues(alpha: 0.18),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Material(
            color: Colors.white,
            child: InkWell(
              onTap: onTap,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CityImage(city: city, networkEnabled: networkImage),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.45, 1],
                        colors: [Colors.transparent, Color(0xCC061A3A)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 18,
                    right: 18,
                    bottom: 16,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'DESTINATION',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white70,
                                  letterSpacing: 1.4,
                                ),
                              ),
                              Text(
                                city.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: isSelected
                              ? const _Pill(
                                  key: ValueKey('selected'),
                                  icon: Icons.check_rounded,
                                  label: 'Selected',
                                )
                              : const _Pill(
                                  key: ValueKey('select'),
                                  icon: Icons.flight_takeoff_rounded,
                                  label: 'Fly here',
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    if (count > 12) {
      return Text(
        '${current + 1} / $count',
        style: Theme.of(context).textTheme.labelMedium,
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == current ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: i == current ? color : color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
