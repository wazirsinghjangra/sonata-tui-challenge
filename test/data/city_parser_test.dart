import 'package:flutter_test/flutter_test.dart';
import 'package:tui_challenge/data/parsers/city_parser.dart';

void main() {
  const parser = CityParser();
  final baseUrl = Uri.parse('http://localhost:8000');

  group('CityParser', () {
    test('parses names and resolves relative image URLs', () {
      final cities = parser.parse({
        'cities': [
          {'name': 'London', 'imageUrl': '/assets/cities/london.svg'},
          {'name': 'Porto', 'imageUrl': 'https://cdn.example.com/porto.svg'},
          {'name': 'Nowhere'},
        ],
      }, baseUrl: baseUrl);

      expect(cities.map((c) => c.name), ['London', 'Porto', 'Nowhere']);
      expect(
        cities[0].imageUrl,
        Uri.parse('http://localhost:8000/assets/cities/london.svg'),
      );
      expect(cities[1].imageUrl, Uri.parse('https://cdn.example.com/porto.svg'));
      expect(cities[2].imageUrl, isNull);
    });

    test('throws on malformed payloads', () {
      expect(() => parser.parse([], baseUrl: baseUrl), throwsFormatException);
      expect(
        () => parser.parse({'cities': 'x'}, baseUrl: baseUrl),
        throwsFormatException,
      );
      expect(
        () => parser.parse({
          'cities': [
            {'name': ''},
          ],
        }, baseUrl: baseUrl),
        throwsFormatException,
      );
    });
  });

  group('CityParser.resolveUrl', () {
    test('keeps a base path prefix', () {
      expect(
        CityParser.resolveUrl(Uri.parse('http://host/api/'), '/cities'),
        Uri.parse('http://host/api/cities'),
      );
      expect(
        CityParser.resolveUrl(Uri.parse('http://host/api'), 'cities'),
        Uri.parse('http://host/api/cities'),
      );
    });

    test('works for a bare host', () {
      expect(
        CityParser.resolveUrl(Uri.parse('http://10.0.2.2:8000'), '/health'),
        Uri.parse('http://10.0.2.2:8000/health'),
      );
    });
  });
}
