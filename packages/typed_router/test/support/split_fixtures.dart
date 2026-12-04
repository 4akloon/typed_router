// A users | user split: users, a user, the user's games, an account page
// at the top level; shown in a MaterialApp at a width the test picks.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import 'material_page_factory.dart';
import 'route_fixtures.dart';
import 'split_screens.dart';
import 'tree_fixtures.dart';

export 'route_fixtures.dart' show AccountRoute;
export 'split_screens.dart';
export 'tree_fixtures.dart' show UserGamesRoute, UserRoute, UsersRoute;

const users = UsersRoute();
const user1 = UserRoute('u1');
const user2 = UserRoute('u2');
const games1 = UserGamesRoute('u1');
const account = AccountRoute();

/// One column: the split is a stack.
const double narrowWidth = 600;

/// Two columns.
const double wideWidth = 1200;

/// Three columns.
const double widestWidth = 1800;

/// The split's columns in the tests: one below 840, two below 1500, three.
int columnsFor(Size size) => switch (size.width) {
  < 840 => 1,
  < 1500 => 2,
  _ => 3,
};

/// The builder of a split; `null` takes the default layout.
typedef SplitBuilder =
    Widget Function(
      BuildContext context,
      TypedRouterState state,
      List<SplitColumn> columns,
    );

/// The split's node: users, a user under them, the user's games under
/// the user. Users has a placeholder, the user one when [userNode] says so.
SplitShellNode<NoParentRoute> usersSplit(
  ScreenLog log, {
  SplitBuilder? builder,
  int Function(Size size) maximumColumns = columnsFor,
  bool usersCanPop = true,
  RouteNode<UserRoute>? userNode,
  List<TreeNode<NoParentRoute>> otherChildren = const [],
}) => SplitShellNode<NoParentRoute>(
  maximumColumns: maximumColumns,
  builder: builder,
  children: [
    RouteNode<UsersRoute>(
      build: (context, route) => UsersScreen(log: log, canPop: usersCanPop),
      placeholder: (context, route) => const Text('Pick a user'),
      children: [
        (userNode ?? userScreenNode(log)).withParent(
          (user) => const UsersRoute(),
        ),
      ],
    ),
    ...otherChildren,
  ],
);

/// The user's node, with the games under it; with [hasPlaceholder], "Pick
/// a section" next to the user while it is on top.
RouteNode<UserRoute> userScreenNode(
  ScreenLog log, {
  bool canPop = true,
  bool hasPlaceholder = false,
  FutureOr<bool> Function(
    BuildContext context,
    UserRoute route,
    TypedRouterState target,
  )?
  onExit,
}) => RouteNode<UserRoute>(
  build: (context, user) =>
      LoggedScreen(label: 'User ${user.userId}', log: log, canPop: canPop),
  placeholder: hasPlaceholder
      ? (context, user) => const Text('Pick a section')
      : null,
  onExit: onExit,
  children: [
    RouteNode<UserGamesRoute>(
      build: (context, games) =>
          LoggedScreen(label: 'Games ${games.userId}', log: log),
    ).withParent((games) => UserRoute(games.userId)),
  ],
);

/// The account page at the top level, under or over the split.
RouteNode<AccountRoute> accountNode(ScreenLog log) => RouteNode<AccountRoute>(
  build: (context, route) => LoggedScreen(label: 'Account', log: log),
);

/// Shows [routes] at [width] in a MaterialApp; the view is reset and the
/// router disposed when the test ends.
Future<TypedRouter> pumpSplitApp(
  WidgetTester tester,
  TypedRoute<Object?> initialRoute, {
  required List<TreeNode<NoParentRoute>> routes,
  double width = wideWidth,
  List<NavigatorObserver> observers = const [],
  ThemeData? theme,
}) async {
  useWidth(tester, width);
  final router = TypedRouter(
    routes: routes,
    initialRoute: initialRoute,
    pageFactory: const MaterialPageFactory(),
    observers: observers,
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(routerConfig: router, theme: theme),
  );
  await tester.pumpAndSettle();
  return router;
}

/// Sets the view to [width] × 800 logical pixels until the test ends.
void useWidth(WidgetTester tester, double width) {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
}

/// Changes the width and lets the frame settle.
Future<void> resizeTo(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 800);
  await tester.pumpAndSettle();
}

/// Navigates with [navigate] and lets the frame settle.
Future<void> settleAfter(WidgetTester tester, void Function() navigate) {
  navigate();
  return tester.pumpAndSettle();
}
