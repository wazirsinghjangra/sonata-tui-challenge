import '../../domain/entities/city.dart';

/// Parses the `GET /cities` payload into domain [City] objects.
///
/// Relative `imageUrl` values are resolved against [baseUrl]; absolute URLs
/// are kept as-is.
class CityParser {
  const CityParser();

  List<City> parse(Object? json, {required Uri baseUrl}) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Expected a JSON object at the root.');
    }
    final list = json['cities'];
    if (list is! List) {
      throw const FormatException("Expected a 'cities' array.");
    }
    return [
      for (var i = 0; i < list.length; i++) _parseCity(list[i], i, baseUrl),
    ];
  }

  City _parseCity(Object? json, int index, Uri baseUrl) {
    if (json is! Map<String, dynamic>) {
      throw FormatException('Expected an object at cities[$index].');
    }
    final name = json['name'];
    if (name is! String || name.trim().isEmpty) {
      throw FormatException('Expected a non-empty string at cities[$index].name.');
    }
    final imageUrl = json['imageUrl'];
    return City(
      name: name.trim(),
      imageUrl: imageUrl is String && imageUrl.isNotEmpty
          ? resolveUrl(baseUrl, imageUrl)
          : null,
    );
  }

  /// Joins [path] onto [baseUrl] while preserving any base path prefix
  /// (e.g. `http://host/api` + `/assets/x.svg` -> `http://host/api/assets/x.svg`).
  static Uri resolveUrl(Uri baseUrl, String path) {
    final parsed = Uri.tryParse(path);
    if (parsed != null && parsed.hasScheme) return parsed;
    final basePath = baseUrl.path.endsWith('/')
        ? baseUrl.path.substring(0, baseUrl.path.length - 1)
        : baseUrl.path;
    final relative = path.startsWith('/') ? path : '/$path';
    return baseUrl.replace(path: '$basePath$relative');
  }
}
