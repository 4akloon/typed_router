// A split inside a tab, a slot over it, and a shell in its detail (spec
// 030, behaviours 34–36).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';
import 'package:typed_router_test/typed_router_test.dart';

import '../support/split_fixtures.dart';

class _UsersBranch {}

class _AccountBranch {}

class _ReportRoute extends TypedRoute<void> {
  const _ReportRoute();

  @override
  List<Object?> get fields => const [];
}

bool _isOnScreen(String text) =>
    find.text(text).hitTestable().evaluate().isNotEmpty;

StatefulShellNode _tabs(
  ScreenLog log, {
  NavigatorSlot? usersSlot,
  List<TreeNode<NoParentRoute>> otherChildren = const [],
}) => StatefulShellNode(
  builder: (context, state, shell) => Column(
    children: [
      const Text('Tab bar'),
      Expanded(child: shell),
    ],
  ),
  branches: [
    BranchNode<_UsersBranch>(
      initial: users,
      navigatorSlot: usersSlot,
      children: [usersSplit(log, otherChildren: otherChildren)],
    ),
    BranchNode<_AccountBranch>(
      initial: account,
      children: [accountNode(log)],
    ),
  ],
);

void main() {
  for (final (form, width) in [('wide', wideWidth), ('narrow', narrowWidth)]) {
    testWidgets('$form: a split inside a tab keeps the tab bar and both panes '
        'across tab switches', (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        user1,
        width: width,
        routes: [_tabs(log)],
      );
      expect(_isOnScreen('Tab bar'), isTrue);

      await settleAfter(tester, () => router.go(account));
      await settleAfter(tester, () => router.go(user1));

      expect(_isOnScreen('Tab bar'), isTrue);
      expect(_isOnScreen('User u1 body'), isTrue);
      expect(log.created, {'Users': 1, 'User u1': 1, 'Account': 1});
      expect(log.disposed, isEmpty);
    });
  }

  testWidgets('a route on the branch slot covers the split inside the tab', (
    tester,
  ) async {
    final log = ScreenLog();
    final slot = NavigatorSlot();
    final router = await pumpSplitApp(
      tester,
      user1,
      routes: [
        _tabs(
          log,
          usersSlot: slot,
          otherChildren: [
            RouteNode<_ReportRoute>(
              build: (context, route) =>
                  LoggedScreen(label: 'Report', log: log),
              parentNavigatorSlot: slot,
            ),
          ],
        ),
      ],
    );

    await settleAfter(tester, () => router.push(const _ReportRoute()).ignore());

    expect(_isOnScreen('Report body'), isTrue);
    expect(_isOnScreen('Users body'), isFalse);
    expect(_isOnScreen('Tab bar'), isTrue);
    expect(tester.getSize(find.byType(LoggedScreen).last).width, wideWidth);
  });

  testWidgets('a shell in the detail shows its navigator in the detail pane', (
    tester,
  ) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      user1,
      routes: [
        SplitShellNode<NoParentRoute>(
          maximumColumns: columnsFor,
          children: [
            RouteNode<UsersRoute>(
              build: (context, route) => UsersScreen(log: log),
              children: [
                ShellNode<UsersRoute>(
                  builder: (context, state, navigator) => Column(
                    children: [
                      const Text('Detail frame'),
                      Expanded(child: navigator),
                    ],
                  ),
                  children: [userScreenNode(log).withParent((user) => users)],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    await settleAfter(tester, () => router.push(user2).ignore());
    expect(_isOnScreen('Users body'), isTrue);
    expect(
      tester.getTopLeft(find.text('Detail frame')).dx,
      greaterThanOrEqualTo(wideWidth / 2),
    );

    await tester.systemBack();

    expect(router.state.toString(), '[UsersRoute() > [UserRoute(u1)]]');
    expect(_isOnScreen('Detail frame'), isTrue);
  });
}
