import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tui_challenge/domain/entities/trip_data.dart';
import 'package:tui_challenge/domain/services/route_finder.dart';
import 'package:tui_challenge/main.dart';
import 'package:tui_challenge/presentation/controllers/trip_planner_controller.dart';

import 'helpers/fakes.dart';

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

  Future<void> pumpApp(WidgetTester tester, {Size size = const Size(420, 900)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TripPlannerApp(controller: controller, networkMedia: false),
    );
  }

  Finder field(String key) => find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byType(TextField),
      );

  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).first,
      );

  testWidgets('shows loading, then the carousel and search form', (tester) async {
    final completer = Completer<TripData>();
    repository.willComplete(completer);

    await pumpApp(tester);
    expect(find.text('Fetching flight connections…'), findsOneWidget);

    completer.complete(sampleTripData());
    await tester.pumpAndSettle();

    expect(find.text('Explore destinations'), findsOneWidget);
    expect(find.byKey(const Key('destination-carousel')), findsOneWidget);
    expect(find.text('London'), findsWidgets);
    expect(find.byKey(const Key('departure-field')), findsOneWidget);
    expect(find.text('Where would you like to go?'), findsOneWidget);
  });

  testWidgets('shows an error with a working retry', (tester) async {
    repository
      ..willThrow('Server unreachable')
      ..willReturn(sampleTripData());

    await pumpApp(tester);
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Server unreachable'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Explore destinations'), findsOneWidget);
    expect(repository.calls, 2);
  });

  testWidgets('shows the empty state for an empty dataset', (tester) async {
    repository.willReturn(TripData(connections: const [], cities: const []));

    await pumpApp(tester);
    await tester.pumpAndSettle();

    expect(find.text('No flights available'), findsOneWidget);
  });

  testWidgets('tapping a carousel card prefills the destination', (tester) async {
    repository.willReturn(sampleTripData());
    await pumpApp(tester);
    await tester.pumpAndSettle();

    // First card is "London" (cities are sorted).
    await tester.tap(find.text('Fly here').first);
    await tester.pumpAndSettle();

    expect(controller.state.destination, 'London');
    expect(
      tester.widget<TextField>(field('destination-field')).controller!.text,
      'London',
    );
    expect(find.text('Selected'), findsOneWidget);
  });

  testWidgets('autocomplete selection shows the cheapest route and total', (tester) async {
    repository.willReturn(sampleTripData());
    await pumpApp(tester);
    await tester.pumpAndSettle();

    await tester.enterText(field('departure-field'), 'lon');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'London'));
    await tester.pumpAndSettle();

    await tester.enterText(field('destination-field'), 'Sydney');
    await tester.pumpAndSettle();

    await scrollTo(tester, find.byKey(const Key('total-price')));

    expect(find.text('₹320'), findsOneWidget);
    expect(find.text('1 stop'), findsOneWidget);
    expect(find.text('London → Tokyo'), findsOneWidget);
    expect(find.text('Tokyo → Sydney'), findsOneWidget);
    expect(find.text('₹220'), findsOneWidget);
    expect(find.text('₹100'), findsOneWidget);
  });

  testWidgets('communicates when no route exists', (tester) async {
    repository.willReturn(sampleTripData());
    await pumpApp(tester);
    await tester.pumpAndSettle();

    controller
      ..selectDeparture('Porto')
      ..selectDestination('Tokyo');
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('No route found'));

    expect(find.text('No route found'), findsOneWidget);
  });

  testWidgets('swap button exchanges the cities', (tester) async {
    repository.willReturn(sampleTripData());
    await pumpApp(tester);
    await tester.pumpAndSettle();

    controller
      ..selectDeparture('London')
      ..selectDestination('Porto');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('swap-button')));
    await tester.tap(find.byKey(const Key('swap-button')));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(field('departure-field')).controller!.text,
      'Porto',
    );
    expect(
      tester.widget<TextField>(field('destination-field')).controller!.text,
      'London',
    );
  });

  testWidgets('lays out side by side on wide screens', (tester) async {
    repository.willReturn(sampleTripData());
    await pumpApp(tester, size: const Size(1280, 1000));
    await tester.pumpAndSettle();

    controller
      ..selectDeparture('London')
      ..selectDestination('Sydney');
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const Key('total-price')));

    expect(tester.takeException(), isNull);
    expect(find.text('₹320'), findsOneWidget);
  });
}
