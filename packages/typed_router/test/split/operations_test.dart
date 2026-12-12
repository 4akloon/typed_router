// The router's operations need no new rules in a split: go selects, push
// goes deeper, slots cover both panes (spec 030, behaviours 13–18).

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/operation_fixtures.dart' show ResultProbe;
import '../support/split_fixtures.dart';

bool _isOnScreen(String text) =>
    find.text(text).hitTestable().evaluate().isNotEmpty;

void main() {
  testWidgets('go to another user from the games shifts the window back', (
    tester,
  ) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(tester, user1, routes: [usersSplit(log)]);
    final games = ResultProbe(router.push(games1));
    await tester.pumpAndSettle();

    await settleAfter(tester, () => router.go(user2));

    expect(router.state.toString(), '[UsersRoute() > UserRoute(u2)]');
    expect(_isOnScreen('Users body'), isTrue);
    expect(_isOnScreen('User u2 body'), isTrue);
    expect(games.completions, [null]);
    expect(log.created['Users'], 1);
    expect(log.disposed['Users'], isNull);
  });

  testWidgets('push shifts the window: the user beside the games', (
    tester,
  ) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(tester, user1, routes: [usersSplit(log)]);

    await settleAfter(tester, () => router.push(games1).ignore());

    expect(_isOnScreen('User u1 body'), isTrue);
    expect(_isOnScreen('Games u1 body'), isTrue);
    expect(_isOnScreen('Users body'), isFalse);
    expect(log.created, {'Users': 1, 'User u1': 1, 'Games u1': 1});
  });

  testWidgets('push of a second detail stacks it and back returns the first', (
    tester,
  ) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(tester, user1, routes: [usersSplit(log)]);

    await settleAfter(tester, () => router.push(user2).ignore());
    expect(
      router.state.toString(),
      '[UsersRoute() > UserRoute(u1) > UserRoute(u2)]',
    );
    await settleAfter(tester, router.pop);

    expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
    expect(_isOnScreen('User u1 body'), isTrue);
  });

  testWidgets('the list highlights the selection through routeAfter in both '
      'forms', (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(tester, user1, routes: [usersSplit(log)]);
    expect(find.text('Open: UserRoute(u1)'), findsOneWidget);

    await settleAfter(tester, () => router.go(user2));
    expect(find.text('Open: UserRoute(u2)'), findsOneWidget);

    await resizeTo(tester, narrowWidth);
    await settleAfter(tester, () => router.go(user1));
    expect(
      find.text('Open: UserRoute(u1)', skipOffstage: false),
      findsOneWidget,
    );
    await settleAfter(tester, router.pop);
    expect(find.text('Open: none'), findsOneWidget);
  });

  testWidgets('a route on the root slot covers both panes and back returns '
      'the split', (tester) async {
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
              parentNavigatorSlot: NavigatorSlot.root,
            ),
          ],
        ),
      ],
    );

    await settleAfter(tester, () => router.push(account).ignore());
    expect(_isOnScreen('Account body'), isTrue);
    expect(_isOnScreen('Users body'), isFalse);
    expect(_isOnScreen('User u1 body'), isFalse);

    await settleAfter(tester, router.pop);
    expect(_isOnScreen('Users body'), isTrue);
    expect(_isOnScreen('User u1 body'), isTrue);
    expect(log.created, {'Users': 1, 'User u1': 1, 'Account': 1});
  });

  testWidgets('a deep link into a deeper level shows its last columns when '
      'wide, a stack when narrow', (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      games1,
      routes: [usersSplit(log)],
    );

    expect(
      router.state.toString(),
      '[UsersRoute() > UserRoute(u1) > UserGamesRoute(u1)]',
    );
    expect(_isOnScreen('User u1 body'), isTrue);
    expect(_isOnScreen('Games u1 body'), isTrue);

    await resizeTo(tester, narrowWidth);
    expect(_isOnScreen('User u1 body'), isFalse);
    expect(_isOnScreen('Games u1 body'), isTrue);
  });
}
