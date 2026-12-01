// go into a branch whose kept stack holds equal routes keeps their pages and
// gives them the new values; routes whose fields lack value equality are
// never equal, so their pages are built anew.

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/tabs_fixtures.dart';

/// Tabs of rooms and of searches, whose route keeps a list among its fields.
Future<TypedRouter> pumpSearchTabs(WidgetTester tester, ScreenLog log) async {
  final router = TypedRouter(
    routes: [
      StatefulShellNode(
        builder: (context, state, shell) => shell,
        branches: [
          roomsBranch(log),
          BranchNode<FriendsBranch>(
            initial: const SearchRoute(['all']),
            children: [
              RouteNode<SearchRoute>(
                build: (context, search) =>
                    LoggedScreen('Search ${search.tags.join()}', log),
              ),
            ],
          ),
        ],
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
  testWidgets('go into a branch whose kept stack holds equal routes keeps '
      'their State', (tester) async {
    final log = ScreenLog();
    final router = await pumpTabsApp(tester, rooms, log: log);
    await settled(tester, () => router.go(const FriendRoute('ann')));
    await settled(tester, () => shellOf(tester).goBranch<RoomsBranch>());

    const again = FriendRoute('ann');
    // Built at runtime: equal to `again`, not the same const value.
    final friend = FriendRoute(['a', 'nn'].join());
    await settled(tester, () => router.go(friend));

    expect(router.state.routes, const [friends, again]);
    expect(router.state.top, same(friend));
    expect(log.created.where((text) => text == 'Friend ann'), hasLength(1));
    expect(log.created.where((text) => text == 'Friends'), hasLength(1));
  });

  testWidgets('go into a branch whose kept stack holds routes with fields '
      'without value equality builds their pages anew', (tester) async {
    final log = ScreenLog();
    final router = await pumpSearchTabs(tester, log);
    await settled(tester, () => router.go(SearchRoute(List.of(const ['a']))));
    await settled(tester, () => shellOf(tester).goBranch<RoomsBranch>());

    await settled(tester, () => router.go(SearchRoute(List.of(const ['a']))));

    expect(log.created.where((text) => text == 'Search a'), hasLength(2));
    expect(find.text('Search a'), findsOneWidget);
  });
}
