// What a split checks, and a split opened with a page that is not its
// first route (spec 030, Validation).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/material_page_factory.dart';
import '../support/split_fixtures.dart';

Matcher _argumentError(String message) => throwsA(
  isA<ArgumentError>().having((error) => '$error', 'text', contains(message)),
);

void main() {
  test('a split without children fails when the router is built', () {
    expect(
      () => TypedRouter(
        routes: const [
          SplitShellNode<NoParentRoute>(
            maximumColumns: columnsFor,
            children: [],
          ),
        ],
        initialRoute: users,
        pageFactory: const MaterialPageFactory(),
      ),
      _argumentError('A SplitShellNode has no children.'),
    );
  });

  test('slot checks cover the navigatorSlot of a split', () {
    final slot = NavigatorSlot();
    expect(
      () => TypedRouter(
        routes: [
          SplitShellNode<NoParentRoute>(
            maximumColumns: columnsFor,
            navigatorSlot: slot,
            children: [
              RouteNode<UsersRoute>(
                build: (context, route) => const Text('Users'),
              ),
            ],
          ),
          ShellNode<NoParentRoute>(
            builder: (context, state, navigator) => navigator,
            navigatorSlot: slot,
            children: [
              RouteNode<AccountRoute>(
                build: (context, route) => const Text('Account'),
              ),
            ],
          ),
        ],
        initialRoute: users,
        pageFactory: const MaterialPageFactory(),
      ),
      _argumentError('A NavigatorSlot is given to two shells or branches.'),
    );
  });

  testWidgets('a negative maximumColumns fails with the number', (
    tester,
  ) async {
    await pumpSplitApp(
      tester,
      users,
      routes: [usersSplit(ScreenLog(), maximumColumns: (size) => -1)],
    );

    expect(
      tester.takeException(),
      isA<ArgumentError>().having((error) => '$error', 'text', contains('-1')),
    );
  });

  testWidgets('a split opened by pushing a deeper page shows it alone, the '
      'whole width', (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      account,
      routes: [accountNode(log), usersSplit(log)],
    );

    await settleAfter(tester, () => router.push(user1).ignore());

    expect(router.state.toString(), 'AccountRoute() > [UserRoute(u1)]');
    expect(find.text('User u1 body'), findsOneWidget);
    expect(tester.getSize(find.byType(LoggedScreen).last).width, wideWidth);
  });
}
