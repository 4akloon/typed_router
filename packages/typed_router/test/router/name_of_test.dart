// router.nameOf gives the name of the node that shows a route: what observers
// see as RouteSettings.name, for code that listens to the router.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/tabs_fixtures.dart';

/// Tabs of named rooms and friends; an unnamed account on the root.
Future<TypedRouter> pumpNamedTabs(WidgetTester tester) async {
  final router = TypedRouter(
    routes: [
      StatefulShellNode(
        builder: (context, state, shell) => shell,
        branches: [
          BranchNode<RoomsBranch>(
            initial: rooms,
            children: [
              RouteNode<RoomsRoute>(
                name: 'rooms list',
                build: (context, rooms) => const Text('Rooms'),
              ),
            ],
          ),
          BranchNode<FriendsBranch>(
            initial: friends,
            children: [
              RouteNode<FriendsRoute>(
                name: 'friends list',
                build: (context, friends) => const Text('Friends'),
              ),
            ],
          ),
        ],
      ),
      RouteNode<AccountRoute>(
        build: (context, account) => const Text('Account'),
      ),
    ],
    initialRoute: rooms,
    pageFactory: const TestPageFactory(),
  );
  addTearDown(router.dispose);
  await pumpWidgetsRouter(tester, router);
  return router;
}

void main() {
  testWidgets('nameOf gives the node\'s name, or null for a node without '
      'one', (tester) async {
    final router = await pumpNamedTabs(tester);

    expect(router.nameOf(rooms), 'rooms list');
    expect(router.nameOf(const AccountRoute()), isNull);
  });

  testWidgets('nameOf names a route of a branch not shown', (tester) async {
    final router = await pumpNamedTabs(tester);

    expect(router.nameOf(friends), 'friends list');
  });

  testWidgets('nameOf a route type without a node throws the ArgumentError of '
      'a navigation', (tester) async {
    final router = await pumpNamedTabs(tester);

    expect(
      () => router.nameOf(routeWithoutNode),
      throwsA(
        isA<ArgumentError>().having(
          (error) => '$error',
          'message',
          contains('has no node in the route tree'),
        ),
      ),
    );
    expect(() => router.go(routeWithoutNode), throwsArgumentError);
  });

  testWidgets('nameOf equals the RouteSettings.name of the route\'s page', (
    tester,
  ) async {
    final router = await pumpNamedTabs(tester);

    final pageName = ModalRoute.of(
      tester.element(find.text('Rooms')),
    )?.settings.name;

    expect(router.nameOf(router.state.top), pageName);
  });
}
