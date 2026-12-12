// A split under a route, a split in a split, two lists in one split and a
// split's redirect (spec 030, decisions 4 and 17; review of 030).

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/split_fixtures.dart';

bool _isOnScreen(String text) =>
    find.text(text).hitTestable().evaluate().isNotEmpty;

void main() {
  testWidgets('a split under a route takes its list placed with withParent', (
    tester,
  ) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      user1,
      routes: [
        RouteNode<AccountRoute>(
          build: (context, route) => LoggedScreen(label: 'Account', log: log),
          children: [
            SplitShellNode<AccountRoute>(
              maximumColumns: columnsFor,
              children: [
                RouteNode<UsersRoute>(
                  build: (context, route) => UsersScreen(log: log),
                  children: [userScreenNode(log).withParent((user) => users)],
                ).withParent((users) => account),
              ],
            ),
          ],
        ),
      ],
    );

    expect(
      router.state.toString(),
      'AccountRoute() > [UsersRoute() > UserRoute(u1)]',
    );
    expect(_isOnScreen('Users body'), isTrue);
    expect(_isOnScreen('User u1 body'), isTrue);
  });

  testWidgets('a split in the detail of a split shows three panes', (
    tester,
  ) async {
    final log = ScreenLog();
    await pumpSplitApp(
      tester,
      games1,
      width: 1800,
      routes: [
        SplitShellNode<NoParentRoute>(
          maximumColumns: columnsFor,
          children: [
            RouteNode<UsersRoute>(
              build: (context, route) => UsersScreen(log: log),
              children: [
                SplitShellNode<UsersRoute>(
                  maximumColumns: columnsFor,
                  children: [userScreenNode(log).withParent((user) => users)],
                ),
              ],
            ),
          ],
        ),
      ],
    );

    expect(_isOnScreen('Users body'), isTrue);
    expect(_isOnScreen('User u1 body'), isTrue);
    expect(_isOnScreen('Games u1 body'), isTrue);
  });

  testWidgets('go between two first routes of a split', (
    tester,
  ) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      user1,
      routes: [
        usersSplit(
          log,
          otherChildren: [
            RouteNode<AccountRoute>(
              build: (context, route) =>
                  LoggedScreen(label: 'Account', log: log),
            ),
          ],
        ),
      ],
    );

    await settleAfter(tester, () => router.go(account));
    expect(router.state.toString(), '[AccountRoute()]');
    expect(_isOnScreen('Account body'), isTrue);
    expect(_isOnScreen('Pick a user'), isFalse);
    expect(
      tester.getSize(find.byType(LoggedScreen).hitTestable()).width,
      wideWidth,
    );

    await settleAfter(tester, () => router.go(user2));
    expect(_isOnScreen('Users body'), isTrue);
    expect(_isOnScreen('User u2 body'), isTrue);
    await resizeTo(tester, narrowWidth);
    expect(_isOnScreen('User u2 body'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the redirect of a split guards the routes inside it', (
    tester,
  ) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      account,
      routes: [
        accountNode(log),
        SplitShellNode<NoParentRoute>(
          maximumColumns: columnsFor,
          redirect: (context, target) => account,
          children: [
            RouteNode<UsersRoute>(
              build: (context, route) => UsersScreen(log: log),
            ),
          ],
        ),
      ],
    );

    await settleAfter(tester, () => router.go(users));

    expect(router.state.toString(), 'AccountRoute()');
  });
}
