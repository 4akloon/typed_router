// goBranch of tabs that are not on the active path shows them: the outer tabs
// switch to the branch that holds them, a StatefulShell kept from before acts
// on the current tabs, and tabs nowhere go to the branch's initial route.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/exit_fixtures.dart';
import '../support/nested_tabs_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/tabs_fixtures.dart';

Future<TypedRouter> pumpNestedTabs(WidgetTester tester) async {
  final router = TypedRouter(
    routes: nestedTabsRoutes(ScreenLog()),
    initialRoute: rooms,
    pageFactory: const TestPageFactory(),
  );
  addTearDown(router.dispose);
  await pumpWidgetsRouter(tester, router);
  await tester.pumpAndSettle();
  return router;
}

/// Shows the account branch of the outer tabs; the inner tabs stay in the
/// rooms branch, not on the active path.
Future<StatefulShell> innerShellCoveredByAccount(WidgetTester tester) async {
  final inner = shellWith(tester, FriendsBranch);
  await settled(tester, () => shellWith(tester, OuterAccount).goBranchAt(1));
  return inner;
}

void main() {
  testWidgets('goBranch of inner tabs in a branch not shown switches the '
      'outer tabs too', (tester) async {
    final router = await pumpNestedTabs(tester);
    await settled(tester, () => router.go(ann));
    await settled(tester, () => shellWith(tester, RoomsBranch).goBranchAt(0));
    final inner = await innerShellCoveredByAccount(tester);

    await settled(tester, inner.goBranch<FriendsBranch>);

    expect(router.state.routes, const [friends, ann]);
    expect(find.text('Friend ann'), findsOneWidget);
    await settled(tester, () => shellWith(tester, OuterAccount).goBranchAt(1));
    expect(router.state.routes, const [AccountRoute()]);
  });

  testWidgets('goBranchAt and resetBranchAt do the same', (tester) async {
    final router = await pumpNestedTabs(tester);
    final room = ResultProbe(router.push(room7));
    await tester.pumpAndSettle();
    var inner = await innerShellCoveredByAccount(tester);

    await settled(tester, () => inner.goBranchAt(1));
    expect(router.state.routes, const [friends]);

    await settled(tester, () => router.go(ann));
    inner = await innerShellCoveredByAccount(tester);
    await settled(tester, () => inner.resetBranchAt(1));
    expect(router.state.routes, const [friends]);
    expect(room.isCompleted, isFalse);
    await settled(tester, () => shellWith(tester, RoomsBranch).goBranchAt(0));
    expect(router.state.routes, const [rooms, room7]);
  });

  testWidgets('a StatefulShell kept from before the tabs were rebuilt acts on '
      'the current tabs', (tester) async {
    final router = await pumpTabsApp(tester, rooms);
    final kept = shellOf(tester);
    await settled(tester, () => router.go(const AccountRoute()));
    await settled(tester, () => router.go(room7));

    await settled(tester, kept.goBranch<FriendsBranch>);

    expect(router.state.routes, const [friends]);
    await settled(tester, () => shellOf(tester).goBranch<RoomsBranch>());
    expect(router.state.routes, const [rooms, room7]);
  });

  testWidgets('a StatefulShell of tabs nowhere on the stack goes to the '
      'branch\'s initial route', (tester) async {
    final router = await pumpTabsApp(tester, rooms);
    final kept = shellOf(tester);
    await settled(tester, () => router.go(const AccountRoute()));

    await settled(tester, kept.goBranch<FriendsBranch>);

    expect(router.state.routes, const [friends]);
    expect(find.text('Friends'), findsOneWidget);
  });

  testWidgets('onExit of a page that goBranch of nested tabs keeps alive in '
      'a branch is not asked', (tester) async {
    final log = ExitLog();
    final router = await pumpExitApp(
      tester,
      log,
      routes: [
        StatefulShellNode(
          builder: (context, state, shell) => shell,
          branches: [
            BranchNode<OuterRooms>(
              initial: rooms,
              children: [exitTabsRoutes(log).first],
            ),
            BranchNode<OuterAccount>(
              initial: const AccountRoute(),
              children: [
                RouteNode<AccountRoute>(
                  build: (context, account) => const Text('Account'),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    final inner = await innerShellCoveredByAccount(tester);

    await settled(tester, inner.goBranch<FriendsBranch>);

    expect(log.asked, isEmpty);
    expect(router.state.routes, const [friends]);
    expect(find.text('Friends'), findsOneWidget);
  });
}
