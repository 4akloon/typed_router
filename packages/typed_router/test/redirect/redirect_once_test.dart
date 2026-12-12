// One check runs each redirect once for each route value it guards: an
// ancestor several entries share, and a shell they stand in, answer once;
// every route of a node still gets its own answer.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/tabs_fixtures.dart';

/// How often each redirect ran.
class _Calls {
  int shellRedirects = 0;
  int roomsRedirects = 0;
  final List<RoomRoute> roomRedirects = [];

  void clear() {
    shellRedirects = 0;
    roomsRedirects = 0;
    roomRedirects.clear();
  }
}

Future<TypedRouter> _pump(WidgetTester tester, _Calls calls) async {
  final router = TypedRouter(
    routes: [
      ShellNode<NoParentRoute>(
        builder: (context, state, navigator) => navigator,
        redirect: (context, target) {
          calls.shellRedirects++;
          return null;
        },
        children: [
          RouteNode<RoomsRoute>(
            build: (context, rooms) => const Text('Rooms'),
            redirect: (context, rooms, target) {
              calls.roomsRedirects++;
              return null;
            },
            children: [
              RouteNode<RoomRoute>(
                build: (context, room) => Text('Room ${room.id.value}'),
                redirect: (context, room, target) {
                  calls.roomRedirects.add(room);
                  return null;
                },
              ).withParent((room) => const RoomsRoute()),
            ],
          ),
        ],
      ),
      RouteNode<AccountRoute>(
        build: (context, account) => const Text('Account'),
      ),
    ],
    initialRoute: room7,
    pageFactory: const TestPageFactory(),
  );
  addTearDown(router.dispose);
  await pumpWidgetsRouter(tester, router);
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('one check runs each redirect once for each route it guards', (
    tester,
  ) async {
    final calls = _Calls();
    final router = await _pump(tester, calls);
    router
      ..push(room8).ignore()
      ..push(const RoomRoute(RoomId(9))).ignore();
    await tester.pumpAndSettle();
    calls.clear();

    router.refresh();
    await tester.pumpAndSettle();

    expect(calls.shellRedirects, 1);
    expect(calls.roomsRedirects, 1);
    expect(calls.roomRedirects, const [room7, room8, RoomRoute(RoomId(9))]);
  });

  testWidgets('a shell in the stack twice runs its redirect once', (
    tester,
  ) async {
    final calls = _Calls();
    final router = await _pump(tester, calls);
    router
      ..push(const AccountRoute()).ignore()
      ..push(room8).ignore();
    await tester.pumpAndSettle();
    calls.clear();

    router.refresh();
    await tester.pumpAndSettle();

    expect(calls.shellRedirects, 1);
  });

  testWidgets('tabs in the stack twice, in two branches, run their redirect '
      'once', (tester) async {
    var tabsRedirects = 0;
    final router = await pumpTabsApp(
      tester,
      room7,
      redirect: (context, target) {
        tabsRedirects++;
        return null;
      },
    );
    await tester.pumpAndSettle();
    router
      ..push(const AccountRoute()).ignore()
      ..push(const FriendRoute('ann')).ignore();
    await tester.pumpAndSettle();
    tabsRedirects = 0;

    router.refresh();
    await tester.pumpAndSettle();

    expect(tabsRedirects, 1);
  });
}
