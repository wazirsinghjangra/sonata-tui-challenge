import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/city.dart';
import '../theme/app_theme.dart';

/// Carousel artwork for a [City]. SVG illustrations are loaded from the API;
/// a gradient placeholder is shown while loading, on error, or when
/// [networkEnabled] is false (tests / offline).
class CityImage extends StatelessWidget {
  const CityImage({super.key, required this.city, this.networkEnabled = true});

  final City city;
  final bool networkEnabled;

  @override
  Widget build(BuildContext context) {
    final url = city.imageUrl;
    final placeholder = _Placeholder(name: city.name);
    if (url == null || !networkEnabled) return placeholder;
    return SvgPicture.network(
      url.toString(),
      fit: BoxFit.cover,
      placeholderBuilder: (_) => placeholder,
      errorBuilder: (_, _, _) => placeholder,
      semanticsLabel: 'Illustration of ${city.name}',
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
      child: Center(
        child: Icon(
          Icons.location_city_rounded,
          size: 64,
          color: Colors.white.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}
