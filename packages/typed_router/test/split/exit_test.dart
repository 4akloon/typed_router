// onExit in a split is asked the same in both forms (spec 030,
// behaviours 29–30).

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';
import 'package:typed_router_test/typed_router_test.dart';

import '../support/split_fixtures.dart';

void main() {
  for (final (form, width) in [('wide', wideWidth), ('narrow', narrowWidth)]) {
    testWidgets('$form: onExit of a detail is asked on back, go and pop', (
      tester,
    ) async {
      final log = ScreenLog();
      final asked = <String>[];
      final router = await pumpSplitApp(
        tester,
        user1,
        width: width,
        routes: [
          usersSplit(
            log,
            userNode: userScreenNode(
              log,
              onExit: (context, user, target) {
                asked.add('$target');
                return false;
              },
            ),
          ),
        ],
      );

      await tester.systemBack();
      await settleAfter(tester, () => router.go(user2));
      await settleAfter(tester, router.pop);

      expect(asked, hasLength(3));
      expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
      expect(find.text('Open: UserRoute(u1)', skipOffstage: false), findsOne);
    });

    testWidgets('$form: onExit of the list is asked on back and on go away', (
      tester,
    ) async {
      final log = ScreenLog();
      var askedCount = 0;
      final router = await pumpSplitApp(
        tester,
        account,
        width: width,
        routes: [
          accountNode(log),
          SplitShellNode<NoParentRoute>(
            maximumColumns: columnsFor,
            children: [
              RouteNode<UsersRoute>(
                build: (context, route) => UsersScreen(log: log),
                onExit: (context, route, target) {
                  askedCount++;
                  return false;
                },
              ),
            ],
          ),
        ],
      );
      await settleAfter(tester, () => router.push(users).ignore());

      await tester.systemBack();
      await settleAfter(tester, () => router.go(account));

      expect(askedCount, 2);
      expect(router.state.toString(), 'AccountRoute() > [UsersRoute()]');
    });
  }
}
