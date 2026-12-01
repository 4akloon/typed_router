// Go keeps what it can of the tabs: their instance anywhere on the active path,
// the common prefix of a kept branch stack, the stacks of nested tabs.

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/nested_tabs_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/tabs_fixtures.dart';

void main() {
  testWidgets('go to a route of another branch keeps the common prefix of '
      'its kept stack', (tester) async {
    final log = ScreenLog();
    final router = await pumpTabsApp(tester, room7, log: log);
    await settled(tester, () => shellOf(tester).goBranch<FriendsBranch>());

    await settled(tester, () => router.go(room8));

    expect(router.state.routes, const [rooms, room8]);
    expect(log.created.where((text) => text == 'Rooms'), hasLength(1));
    expect(find.text('Room 8'), findsOneWidget);
    expect(find.text('Friends'), findsNothing);
  });

  testWidgets('go reuses the tabs wherever they stand on the active path', (
    tester,
  ) async {
    final router = await pumpTabsApp(tester, const AccountRoute());
    await settled(tester, () => router.push(room7).ignore());
    await settled(tester, () => shellOf(tester).goBranch<FriendsBranch>());

    await settled(tester, () => router.go(const FriendRoute('bob')));

    expect(
      router.state.toString(),
      '{RoomsBranch: [RoomRoute(RoomId(7))] | '
      '*FriendsBranch: [FriendsRoute() > FriendRoute(bob)]}',
    );
    expect(find.text('Friend bob'), findsOneWidget);
    expect(find.text('Account', skipOffstage: false), findsNothing);
  });

  testWidgets('nested tabs keep their stacks when the outer tabs switch', (
    tester,
  ) async {
    final router = TypedRouter(
      routes: nestedTabsRoutes(ScreenLog()),
      initialRoute: rooms,
      pageFactory: const TestPageFactory(),
    );
    addTearDown(router.dispose);
    await pumpWidgetsRouter(tester, router);
    final room = ResultProbe(router.push(room7));
    await tester.pumpAndSettle();

    await settled(tester, () => shellWith(tester, FriendsBranch).goBranchAt(1));
    await settled(tester, () => shellWith(tester, OuterAccount).goBranchAt(1));
    await settled(tester, () => shellWith(tester, OuterAccount).goBranchAt(0));
    await settled(tester, () => shellWith(tester, FriendsBranch).goBranchAt(0));

    expect(router.state.routes, const [rooms, room7]);
    expect(room.isCompleted, isFalse);
    expect(find.text('Room 7'), findsOneWidget);
  });

  testWidgets('go into a kept branch of inner tabs hidden in a kept branch of '
      'the outer tabs keeps every stack and screen', (tester) async {
    final log = ScreenLog();
    final router = TypedRouter(
      routes: nestedTabsRoutes(log),
      initialRoute: rooms,
      pageFactory: const TestPageFactory(),
    );
    addTearDown(router.dispose);
    await pumpWidgetsRouter(tester, router);
    await settled(tester, () => router.go(ann));
    await settled(tester, () => shellWith(tester, RoomsBranch).goBranchAt(0));
    await settled(tester, () => shellWith(tester, OuterAccount).goBranchAt(1));
    log.created.clear();

    await settled(tester, () => router.go(ann));

    expect(router.state.routes, const [friends, ann]);
    expect(find.text('Friend ann'), findsOneWidget);
    expect(log.created, isEmpty);
    await settled(tester, () => shellWith(tester, RoomsBranch).goBranchAt(0));
    expect(router.state.routes, const [rooms]);
    expect(log.created, isEmpty);
  });
}
