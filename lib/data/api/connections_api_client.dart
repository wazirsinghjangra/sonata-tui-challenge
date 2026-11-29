import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../parsers/city_parser.dart';

/// Thin HTTP client for the local Connections API.
///
/// Returns decoded JSON and throws [ApiException] for transport or HTTP
/// failures. Parsing into domain types is left to the parsers.
class ConnectionsApiClient {
  ConnectionsApiClient({
    required this.baseUrl,
    required http.Client httpClient,
    this.timeout = const Duration(seconds: 10),
  }) : _http = httpClient;

  final Uri baseUrl;
  final Duration timeout;
  final http.Client _http;

  Future<Object?> getConnections() => _getJson('/connections');

  Future<Object?> getCities() => _getJson('/cities');

  Future<Object?> _getJson(String path) async {
    final uri = CityParser.resolveUrl(baseUrl, path);
    final http.Response response;
    try {
      response = await _http.get(uri).timeout(timeout);
    } on TimeoutException catch (error) {
      throw ApiException('Request to $uri timed out.', cause: error);
    } on Exception catch (error) {
      throw ApiException('Could not reach $uri.', cause: error);
    }
    if (response.statusCode != 200) {
      throw ApiException(
        'Request to $uri failed with status ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException catch (error) {
      throw ApiException('Response from $uri is not valid JSON.', cause: error);
    }
  }
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.cause});

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => 'ApiException: $message';
}
