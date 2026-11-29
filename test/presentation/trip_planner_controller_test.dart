import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tui_challenge/domain/entities/trip_data.dart';
import 'package:tui_challenge/domain/services/route_finder.dart';
import 'package:tui_challenge/presentation/controllers/trip_planner_controller.dart';
import 'package:tui_challenge/presentation/controllers/trip_planner_state.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeTripRepository repository;
  late TripPlannerController controller;

  setUp(() {
    repository = FakeTripRepository();
    controller = TripPlannerController(
      repository: repository,
      routeFinder: const DijkstraRouteFinder(),
    );
  });

  tearDown(() => controller.dispose());

  test('starts in the loading state', () {
    expect(controller.state.status, LoadStatus.loading);
  });

  test('exposes data after a successful load', () async {
    repository.willReturn(sampleTripData());

    await controller.load();

    expect(controller.state.status, LoadStatus.ready);
    expect(controller.state.data!.cityNames, hasLength(4));
    expect(controller.state.outcome, isA<RouteIncomplete>());
  });

  test('exposes the error message when loading fails', () async {
    repository.willThrow('offline');

    await controller.load();

    expect(controller.state.status, LoadStatus.failure);
    expect(controller.state.errorMessage, 'offline');
  });

  test('retry after a failure recovers', () async {
    repository
      ..willThrow('offline')
      ..willReturn(sampleTripData());

    await controller.load();
    await controller.load();

    expect(controller.state.status, LoadStatus.ready);
    expect(controller.state.errorMessage, isNull);
  });

  test('reports an empty dataset', () async {
    repository.willReturn(TripData(connections: const [], cities: const []));

    await controller.load();

    expect(controller.state.isEmpty, isTrue);
  });

  group('route search', () {
    setUp(() async {
      repository.willReturn(sampleTripData());
      await controller.load();
    });

    test('computes the cheapest route once both cities are selected', () {
      controller.selectDeparture('London');
      expect(controller.state.outcome, isA<RouteIncomplete>());

      controller.selectDestination('Sydney');

      final outcome = controller.state.outcome as RouteFound;
      expect(outcome.route.cities, ['London', 'Tokyo', 'Sydney']);
      expect(outcome.route.totalPrice, 320);
    });

    test('reports when no route exists', () {
      controller
        ..selectDeparture('Porto')
        ..selectDestination('London');

      expect(controller.state.outcome, isA<NoRouteFound>());
    });

    test('flags identical departure and destination', () {
      controller
        ..selectDeparture('Tokyo')
        ..selectDestination('Tokyo');

      expect(controller.state.outcome, isA<SameCitySelected>());
    });

    test('swaps cities and recomputes the route', () {
      controller
        ..selectDeparture('London')
        ..selectDestination('Porto')
        ..swapCities();

      expect(controller.state.departure, 'Porto');
      expect(controller.state.destination, 'London');
      expect(controller.state.outcome, isA<NoRouteFound>());
    });

    test('clearing a city resets the outcome', () {
      controller
        ..selectDeparture('London')
        ..selectDestination('Porto')
        ..selectDestination(null);

      expect(controller.state.outcome, isA<RouteIncomplete>());
    });

    test('notifies listeners only when the selection changes', () {
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller
        ..selectDeparture('London')
        ..selectDeparture('London');

      expect(notifications, 1);
    });
  });

  group('refresh', () {
    test('keeps data visible and preserves valid selections', () async {
      repository.willReturn(sampleTripData());
      await controller.load();
      controller
        ..selectDeparture('London')
        ..selectDestination('Sydney');

      final completer = Completer<TripData>();
      repository.willComplete(completer);
      final refresh = controller.load();

      expect(controller.state.isRefreshing, isTrue);
      expect(controller.state.status, LoadStatus.ready);
      expect(controller.state.outcome, isA<RouteFound>());

      completer.complete(
        TripData(
          connections: [testLeg('London', 'Porto', 10)],
          cities: sampleTripData().cities.where((c) => c.name != 'Sydney').toList(),
        ),
      );
      await refresh;

      expect(controller.state.isRefreshing, isFalse);
      expect(controller.state.departure, 'London');
      expect(controller.state.destination, isNull, reason: 'Sydney vanished');
    });

    test('a failed refresh keeps the previous data', () async {
      repository
        ..willReturn(sampleTripData())
        ..willThrow('offline');
      await controller.load();

      await controller.load();

      expect(controller.state.status, LoadStatus.failure);
      expect(controller.state.data, isNotNull);

      controller.dismissError();
      expect(controller.state.status, LoadStatus.ready);
    });
  });
}
