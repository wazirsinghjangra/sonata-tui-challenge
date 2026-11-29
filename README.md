# TUI Trip Planner

A Flutter app that finds the **cheapest route** between any two cities in the
Connections API, shows each leg and the total price, plots the journey on a
map, and presents destinations in a swipeable carousel.

## Running

```bash
# 1. Start the API
cd api
python simple_server.py            # or: uvicorn main:app --reload --port 8000

# 2. Run the app (from the project root)
flutter pub get
flutter run                                          # default base URL per platform
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000   # physical device
```

Default base URL: `http://10.0.2.2:8000` on the Android emulator,
`http://localhost:8000` everywhere else.

**Physical Android device over USB:** `10.0.2.2` only exists inside the
emulator. Forward the port and point the app at `localhost`:

```bash
adb reverse tcp:8000 tcp:8000      # re-run after reconnecting the device
flutter run --dart-define=API_BASE_URL=http://localhost:8000
```

The bundled Android Studio run configuration already passes this
`--dart-define`. It also works on emulators once `adb reverse` is set up. Cleartext HTTP is enabled for Android
**debug** builds only (`android/app/src/debug/AndroidManifest.xml`).

```bash
flutter analyze   # No issues found
flutter test      # 70 tests, all passing
```

## Architecture

```
lib/
  main.dart            Composition root: wires concrete classes together
  core/                AppConfig (--dart-define API_BASE_URL)
  domain/              Pure Dart, no Flutter/HTTP
    entities/          GeoPoint, Connection, City, TravelRoute, TripData
    repositories/      TripRepository interface + TripDataException
    services/          RouteFinder interface + DijkstraRouteFinder
  data/
    api/               ConnectionsApiClient (HTTP + JSON decoding only)
    parsers/           ConnectionParser, CityParser (JSON -> entities)
    repositories/      ApiTripRepository implements TripRepository
  presentation/
    controllers/       TripPlannerController (ChangeNotifier) + immutable state
    pages/             TripPlannerPage
    widgets/           Carousel, autocomplete field, results, map, state views
    theme/, formatters.dart
```

- **Dependency inversion:** the controller depends on the `TripRepository` and
  `RouteFinder` interfaces; `main.dart` is the only place that knows about
  HTTP or Dijkstra. That makes each layer testable with fakes.
- **Single responsibility:** the API client only does transport, parsers only
  map JSON, the repository orchestrates and translates errors into
  user-facing `TripDataException`s, and the controller owns screen state.
- **State:** a single immutable `TripPlannerState` with a sealed
  `RouteOutcome` (`RouteIncomplete`, `SameCitySelected`, `RouteFound`,
  `NoRouteFound`). The UI pattern-matches on it exhaustively. The route is
  recomputed whenever the selection or the data changes, so there's no "search"
  button to forget.

## Cheapest-route algorithm

**Dijkstra's algorithm** over a directed graph (city = node,
connection = edge, price = weight), using a binary-heap priority queue with
lazy deletion.

- **Complexity:** O((V + E) log V) time, O(V + E) memory.
- **Directed:** `A → B` does not imply `B → A`.
- **Ties:** costs are compared as `(totalPrice, legCount)`, so of two equally
  cheap routes the one with fewer flights wins.
- Handles cycles, duplicate connections between the same pair, zero and decimal
  prices, unknown cities and unreachable destinations (`null` →
  "No route found").
- Negative prices break Dijkstra's assumptions, so they're rejected (in the
  parser and in the finder).
- **Verification:** besides hand-written edge cases, a property test checks
  300 random graphs against an exhaustive search over every simple path.

## Dependencies

| Package | Why |
| --- | --- |
| `http` | Small, standard HTTP client; `MockClient` makes repository tests easy. |
| `flutter_map` + `latlong2` | Map with OpenStreetMap tiles. No API key or native setup, works on every platform. |
| `flutter_svg` | The API serves carousel images as SVG, which Flutter can't render natively. |
| `collection` | `PriorityQueue` for Dijkstra and list equality (already a transitive SDK dependency). |
| `material_ui` | The Material library in this Flutter version (from the project template). |

I didn't add a state-management package: `ChangeNotifier` and
`ListenableBuilder` are enough for one screen, and the controller stays plain
Dart that's easy to test.

## UX

- A carousel (`PageView`) with a scale effect, page dots and a selected state.
  Tapping a card fills it in as the destination, and the carousel follows
  destination changes made elsewhere.
- Departure and destination fields with autocomplete (prefix matches first,
  then substring matches), a clear button and a swap button.
- A gradient summary card with the total price, number of stops, distance and
  the full path. Below it, an itinerary timeline shows the price and
  great-circle distance of each leg.
- The map draws a polyline for every leg with numbered stop markers, and the
  camera fits the whole route.
- States: loading, error with retry, empty dataset, no route, same city.
  Pull-to-refresh keeps the current data on screen and shows an error banner
  if the refresh fails.
- If `/cities` fails, the planner still works: cities come from
  `/connections` and get placeholder artwork.
- Responsive layout: on wide screens the fields sit in one row and the
  itinerary and map sit side by side.

## Trade-offs and improvements with more time

- Legs are drawn as straight lines on the Mercator projection, so routes that
  cross the Pacific (e.g. LA → Tokyo) go the long way across the map. I'd draw
  geodesic arcs and handle the antimeridian.
- The currency isn't specified by the API; prices are shown in Indian Rupees
  (`₹`, with Indian lakh/crore digit grouping such as `₹12,34,567`). This is a
  single constant in `Formatters`.
- Parsing is strict: one malformed connection fails the whole load instead
  of being dropped silently, because silently dropping data could make the
  "cheapest" route wrong. A partial-load mode with a warning is an option.
- Add caching (offline last-known data), golden tests for the cards,
  integration tests against the live API, localisation, and dark mode.
- If prices could be negative, I'd use Bellman–Ford instead.
