// When a shell's navigator leaves with its level, the router closes its routes
// without a page and the root's observers hear them removed: nobody popped
// them. Its pages go with the navigator, unheard, as natively.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/nested_level_fixtures.dart';
import '../support/observer_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/shell_fixtures.dart';
import '../support/tree_fixtures.dart';

void main() {
  testWidgets('go that removes a shell tells root observers didRemove of its '
      'dialog, not didPop, and nothing of its pages', (tester) async {
    final observer = RemovalLog();
    final router = await pumpObserved(
      tester,
      [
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
        RouteNode<AccountRoute>(
          name: 'account',
          build: (context, account) => const Text('Account'),
        ),
      ],
      users,
      observer,
    );
    final user = ResultProbe(router.push(user1));
    await tester.pumpAndSettle();
    final dialog = ResultProbe(
      showGeneralDialog<void>(
        context: tester.element(find.text('User u1')),
        useRootNavigator: false,
        pageBuilder: (context, animation, secondaryAnimation) =>
            const Text('Dialog'),
      ),
    );
    await tester.pumpAndSettle();
    observer.events.clear();

    await settleAfter(tester, () => router.go(const AccountRoute()));

    expect(observer.events, isNot(contains(startsWith('pop'))));
    expect(observer.events, contains('remove pageless'));
    expect(observer.events, isNot(contains('remove user')));
    expect(user.completions, [null]);
    expect(dialog.completions, [null]);
    expect(find.text('Account'), findsOneWidget);
  });

  testWidgets('leaving levels inside levels closes the routes of the deepest '
      'navigator first', (tester) async {
    final observer = RemovalLog();
    final router = await pumpObserved(
      tester,
      nestedShellRoutes(),
      user1,
      observer,
    );
    for (final (name, text) in [
      ('inner', 'User u1'),
      ('outer', 'User frame'),
    ]) {
      showGeneralDialog<void>(
        context: tester.element(find.text(text)),
        useRootNavigator: false,
        routeSettings: RouteSettings(name: name),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const Text('Dialog'),
      ).ignore();
      await tester.pumpAndSettle();
    }
    observer.events.clear();

    await settleAfter(tester, () => router.go(const AccountRoute()));

    // The dialog in the user's shell, then the one in the users' shell
    // around it.
    expect(
      observer.events.where((event) => event.startsWith('remove')).take(2),
      ['remove inner', 'remove outer'],
    );
  });
}
