// A shell or a tab that leaves the state animates out showing its top page,
// as go_router's: the router closes only the routes without a page left in
// its navigator, which would never complete, and the pages go with it.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/material_page_factory.dart';
import '../support/observer_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/shell_fixtures.dart';
import '../support/tabs_fixtures.dart';
import '../support/tree_fixtures.dart';

/// A Material app over [routes], started at [initialRoute]; disposed when
/// the test ends.
Future<TypedRouter> _pumpMaterial(
  WidgetTester tester,
  List<TreeNode<NoParentRoute>> routes,
  TypedRoute<Object?> initialRoute, {
  List<NavigatorObserver> observers = const [],
  TypedRoute<Object?>? Function(BuildContext context, TypedRouterState target)?
  redirect,
}) async {
  final router = TypedRouter(
    routes: routes,
    initialRoute: initialRoute,
    pageFactory: const MaterialPageFactory(),
    observers: observers,
    redirect: redirect,
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
  return router;
}

/// Users and a user in a shell, account on the root.
List<TreeNode<NoParentRoute>> _shellRoutes() => [
  ShellNode<NoParentRoute>(
    builder: (context, state, navigator) => navigator,
    children: [
      RouteNode<UsersRoute>(
        name: 'users',
        build: (context, users) => const Text('Users'),
        children: [
          RouteNode<UserRoute>(
            name: 'user',
            build: (context, user) => Text('User ${user.userId}'),
          ).withParent((user) => const UsersRoute()),
        ],
      ),
    ],
  ),
  RouteNode<AccountRoute>(build: (context, account) => const Text('Account')),
];

/// Halfway through the transition [navigate] starts.
Future<void> _midTransition(WidgetTester tester, VoidCallback navigate) async {
  navigate();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('a shell that leaves shows its top page while it animates '
      'out', (tester) async {
    final router = await _pumpMaterial(tester, _shellRoutes(), user1);

    await _midTransition(tester, () => router.go(account));

    expect(find.text('User u1'), findsOneWidget);
    expect(find.text('Users'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsOneWidget);
  });

  testWidgets('a tab that leaves through a redirect shows its top page while '
      'it animates out', (tester) async {
    var isSignedIn = true;
    final router = await _pumpMaterial(
      tester,
      tabsRoutes(ScreenLog()),
      ann,
      redirect: (context, target) =>
          isSignedIn || target.top is AccountRoute ? null : account,
    );

    isSignedIn = false;
    await _midTransition(tester, router.refresh);

    expect(find.text('Friend ann'), findsOneWidget);
    expect(find.text('Friends'), findsNothing);
    await tester.pumpAndSettle();
    expect(router.state.routes, const [account]);
  });

  testWidgets('a dialog under a page of a shell that leaves completes with '
      'null, heard as removed', (tester) async {
    final observer = RemovalLog();
    final router = await _pumpMaterial(
      tester,
      _shellRoutes(),
      users,
      observers: [observer],
    );
    final dialog = ResultProbe(
      showDialog<void>(
        context: tester.element(find.text('Users')),
        useRootNavigator: false,
        builder: (context) => const Text('Dialog'),
      ),
    );
    await tester.pumpAndSettle();
    router.push(user1).ignore();
    await tester.pumpAndSettle();

    router.go(account);
    await tester.pumpAndSettle();

    expect(dialog.completions, [null]);
    expect(observer.events, contains('remove pageless'));
    expect(observer.events, isNot(contains('pop pageless')));
    expect(find.text('Account'), findsOneWidget);
  });

  testWidgets('root observers hear no removal of the pages of a shell that '
      'leaves', (tester) async {
    final observer = RemovalLog();
    final router = await _pumpMaterial(
      tester,
      _shellRoutes(),
      user1,
      observers: [observer],
    );
    observer.events.clear();

    router.go(account);
    await tester.pumpAndSettle();

    expect(observer.events, isNot(contains('remove users')));
    expect(observer.events, isNot(contains('remove user')));
  });
}
