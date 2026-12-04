// didWarn, in debug builds: navigation while building, nodes without a name,
// fields without value equality.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/build_phase_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/router_observer_fixtures.dart';

/// Named rooms and searches, whose route keeps a list among its fields.
final List<TreeNode<NoParentRoute>> namedRoutes = [
  RouteNode<RoomsRoute>(
    name: 'rooms',
    build: (context, rooms) => const Text('Rooms'),
  ),
  RouteNode<SearchRoute>(
    name: 'search',
    build: (context, search) => const Text('Search'),
  ),
];

void main() {
  testWidgets('navigating from initState warns with the kind', (tester) async {
    final observer = RecordingObserver();
    final router = TypedRouter(
      routes: [
        RouteNode<RoomsRoute>(
          name: 'rooms',
          build: (context, rooms) =>
              NavigatingScreen((router) => router.push(room7).ignore()),
          children: [
            RouteNode<RoomRoute>(
              name: 'room',
              build: (context, room) => const Text('Room'),
            ).withParent((room) => const RoomsRoute()),
          ],
        ),
      ],
      initialRoute: rooms,
      pageFactory: const TestPageFactory(),
      routerObservers: [observer],
    );
    addTearDown(router.dispose);
    await pumpWidgetsRouter(tester, router);
    tester.takeException();

    expect(observer.warnings, [
      isA<NavigationDuringBuildWarning>().having(
        (warning) => warning.kind,
        'kind',
        NavigationKind.push,
      ),
    ]);
  });

  testWidgets('a node without a name warns once, when the router is built', (
    tester,
  ) async {
    final observer = RecordingObserver();
    final router = TypedRouter(
      routes: appRoutes,
      initialRoute: rooms,
      pageFactory: const TestPageFactory(),
      routerObservers: [observer],
    );
    addTearDown(router.dispose);

    expect(
      [
        for (final warning in observer.warnings.whereType<UnnamedNodeWarning>())
          warning.routeType,
      ],
      unorderedEquals([EditNoteRoute, RoomsRoute, RoomRoute, CreateRoomRoute]),
    );
    router.go(room7);
    expect(observer.warnings, hasLength(4));
  });

  testWidgets('a lambda, List, Set or Map in fields warns once per route '
      'type', (tester) async {
    final observer = RecordingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      routes: namedRoutes,
    );

    router.go(SearchRoute(List.of(const ['a'])));
    router.go(SearchRoute(List.of(const ['b'])));
    await tester.pumpAndSettle();

    expect(observer.warnings, [
      isA<FieldWithoutValueEqualityWarning>()
          .having((warning) => warning.index, 'index', 0)
          .having((warning) => warning.value, 'value', ['a']),
    ]);
  });

  testWidgets('routes with value fields do not warn', (tester) async {
    final observer = RecordingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      routes: namedRoutes,
    );

    router.go(rooms);
    await tester.pumpAndSettle();

    expect(observer.warnings, isEmpty);
  });

  testWidgets('a field without value equality in the initial route warns', (
    tester,
  ) async {
    final observer = RecordingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      routes: namedRoutes,
      initialRoute: SearchRoute(List.of(const ['a'])),
    );

    router.go(rooms);
    await tester.pumpAndSettle();

    expect(
      observer.warnings.whereType<FieldWithoutValueEqualityWarning>(),
      hasLength(1),
    );
  });

  test('a closure, a Set and a Map in fields warn too', () {
    final observer = RecordingObserver();
    final router = TypedRouter(
      routes: [
        RouteNode<_AnyFieldRoute>(
          name: 'any',
          build: (context, route) => const Text('Any'),
        ),
      ],
      initialRoute: const _AnyFieldRoute(null),
      pageFactory: const TestPageFactory(),
      routerObservers: [observer],
    );
    addTearDown(router.dispose);

    final values = <Object>[
      () {},
      <int>{1},
      <int, int>{1: 1},
    ];
    for (final value in values) {
      router.go(_AnyFieldRoute(value));
    }

    expect(
      observer.warnings.whereType<FieldWithoutValueEqualityWarning>(),
      [
        isA<FieldWithoutValueEqualityWarning>().having(
          (warning) => warning.value,
          'value',
          isA<Function>(),
        ),
      ],
      reason: 'once per route type, after the null first value',
    );
  });
}

/// A route with one field of any kind.
class _AnyFieldRoute extends TypedRoute<void> {
  const _AnyFieldRoute(this.value);

  final Object? value;

  @override
  List<Object?> get fields => [value];
}
