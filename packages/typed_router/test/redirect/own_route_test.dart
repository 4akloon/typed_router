// A node's redirect that returns its own route (or an equal copy) lets it
// through at any depth, as null does.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';

const account = AccountRoute();

/// Rooms whose redirect answers with [roomsAnswer], a room whose redirect
/// answers with [roomAnswer], and an account above them.
Future<TypedRouter> pumpOwnRoutes(
  WidgetTester tester, {
  TypedRoute<Object?>? Function(RoomsRoute rooms, TypedRouterState target)?
  roomsAnswer,
  TypedRoute<Object?>? Function(RoomRoute room)? roomAnswer,
  TypedRoute<Object?>? Function(TypedRouterState target)? routerAnswer,
  TypedRoute<Object?> initialRoute = rooms,
}) async {
  final router = TypedRouter(
    routes: [
      RouteNode<RoomsRoute>(
        build: (context, rooms) => const Text('Rooms'),
        redirect: (context, rooms, target) => roomsAnswer?.call(rooms, target),
        children: [
          RouteNode<RoomRoute>(
            build: (context, room) => Text('Room ${room.id.value}'),
            redirect: (context, room, target) => roomAnswer?.call(room),
          ).withParent((room) => const RoomsRoute()),
        ],
      ),
      RouteNode<AccountRoute>(
        build: (context, account) => const Text('Account'),
      ),
    ],
    initialRoute: initialRoute,
    pageFactory: const TestPageFactory(),
    redirect: (context, target) => routerAnswer?.call(target),
  );
  addTearDown(router.dispose);
  await pumpWidgetsRouter(tester, router);
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('a re-check keeps the stack when a lower route\'s redirect '
      'returns its route', (tester) async {
    final router = await pumpOwnRoutes(tester, roomAnswer: (room) => room);
    router
      ..go(room7)
      ..push(account);
    await tester.pumpAndSettle();
    final stateBefore = router.state;
    final notifications = NotificationCounter(router);

    router.refresh();
    await tester.pumpAndSettle();

    expect(router.state, stateBefore);
    expect(notifications.count, 0);
    expect(find.text('Account'), findsOneWidget);
  });

  testWidgets('a re-check keeps the stack when a lower route\'s redirect '
      'returns an equal copy', (tester) async {
    final router = await pumpOwnRoutes(
      tester,
      roomAnswer: (room) => RoomRoute(room.id),
    );
    router
      ..go(room7)
      ..push(account);
    await tester.pumpAndSettle();
    final stateBefore = router.state;
    final notifications = NotificationCounter(router);

    router.refresh();
    await tester.pumpAndSettle();

    expect(router.state, same(stateBefore));
    expect(notifications.count, 0);
    expect(find.text('Account'), findsOneWidget);
  });

  testWidgets('go and push through a route whose redirect returns itself', (
    tester,
  ) async {
    final router = await pumpOwnRoutes(
      tester,
      roomsAnswer: (rooms, target) => const RoomsRoute(),
    );

    router.go(room7);
    await tester.pumpAndSettle();
    expect(router.state.routes, const [rooms, room7]);
    expect(find.text('Room 7'), findsOneWidget);

    router.push(account);
    await tester.pumpAndSettle();
    expect(router.state.routes, const [rooms, room7, account]);
    expect(find.text('Account'), findsOneWidget);
  });

  testWidgets('the router\'s redirect returning the target\'s top lets it '
      'through', (tester) async {
    final router = await pumpOwnRoutes(
      tester,
      routerAnswer: (target) => target.top,
    );

    router.go(room7);
    await tester.pumpAndSettle();

    expect(router.state.routes, const [rooms, room7]);
    expect(find.text('Room 7'), findsOneWidget);
  });

  testWidgets('a node\'s redirect returning the target\'s top lets it '
      'through, as before', (tester) async {
    final router = await pumpOwnRoutes(
      tester,
      roomsAnswer: (rooms, target) => target.top,
    );

    router.go(room7);
    await tester.pumpAndSettle();

    expect(router.state.routes, const [rooms, room7]);
    expect(find.text('Room 7'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
