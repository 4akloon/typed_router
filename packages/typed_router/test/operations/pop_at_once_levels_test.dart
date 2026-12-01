// router.pop of the top page of a shell or tabs takes the page off at once:
// the page in its navigator, or the shell's or tabs' page around it when the
// page is the only one there.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/material_page_factory.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/shell_fixtures.dart';
import '../support/tabs_fixtures.dart';
import '../support/tree_fixtures.dart';

/// Account, and above it a shell with a drawer framing the users.
Future<TypedRouter> pumpDrawerShell(WidgetTester tester) async {
  final router = TypedRouter(
    routes: [
      ShellNode<NoParentRoute>(
        builder: (context, state, navigator) => Scaffold(
          drawer: const Drawer(child: Text('Menu')),
          body: navigator,
        ),
        children: [
          RouteNode<UsersRoute>(build: (context, users) => const Text('Users')),
        ],
      ),
      RouteNode<AccountRoute>(
        build: (context, account) => const Text('Account'),
      ),
    ],
    initialRoute: account,
    pageFactory: const MaterialPageFactory(),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  return router;
}

void main() {
  testWidgets('router.pop of a page in a shell and in a tab leaves its '
      'navigator at once', (tester) async {
    final shellRouter = await pumpShellApp(tester, user1);
    shellRouter.pop();
    expect(isCurrent(tester, 'Users'), isTrue);
    await tester.pumpAndSettle();

    final tabsRouter = await pumpTabsApp(tester, room7);
    await tester.pumpAndSettle();
    tabsRouter.pop();
    expect(isCurrent(tester, 'Rooms'), isTrue);
    await tester.pumpAndSettle();
    expect(tabsRouter.state.routes, const [rooms]);
  });

  testWidgets('router.pop of the only page of a shell takes the shell off '
      'the navigator around it at once', (tester) async {
    final router = await pumpShellApp(tester, account);
    router.push(users);
    await tester.pumpAndSettle();

    router.pop();

    expect(isCurrent(tester, 'Account'), isTrue);
    await tester.pumpAndSettle();
    expect(router.state.routes, const [account]);
    expect(find.text('Users'), findsNothing);
  });

  testWidgets('router.pop of the only page of a tab takes the tabs off the '
      'navigator around them at once', (tester) async {
    final router = await pumpTabsApp(tester, const AccountRoute());
    router.push(rooms).ignore();
    await tester.pumpAndSettle();

    router.pop();

    expect(isCurrent(tester, 'Account'), isTrue);
    await tester.pumpAndSettle();
    expect(router.state.routes, const [AccountRoute()]);
  });

  testWidgets('router.pop of the only page of a shell whose drawer is open '
      'closes the drawer first, as go_router, and records no result', (
    tester,
  ) async {
    final router = await pumpDrawerShell(tester);
    final usersPush = ResultProbe(router.push<Object?>(const UsersRoute()));
    await tester.pumpAndSettle();
    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();

    router.pop('done');
    await tester.pumpAndSettle();
    expect(find.text('Menu'), findsNothing);
    expect(router.state.routes, const [account, UsersRoute()]);

    router.go(account);
    await tester.pumpAndSettle();
    expect(usersPush.completions, [null]);
  });

  testWidgets('the page of a shell is a page of Object?', (tester) async {
    await pumpShellApp(tester, user1);

    final framePage = ModalRoute.of(
      tester.element(find.byType(ListDetailFrame)),
    )?.settings;

    expect(framePage.runtimeType, TestPage<Object?>);
  });
}
