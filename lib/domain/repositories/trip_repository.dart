import '../entities/trip_data.dart';

/// Source of connection and city data.
///
/// Implementations throw a [TripDataException] when data cannot be loaded.
abstract interface class TripRepository {
  Future<TripData> loadTripData();
}

/// A user-presentable failure while loading trip data.
class TripDataException implements Exception {
  const TripDataException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'TripDataException: $message';
}
