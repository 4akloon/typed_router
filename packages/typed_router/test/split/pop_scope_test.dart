// PopScope and pageless routes in a split decide back the same in both
// forms (spec 030, behaviours 31–33).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router_test/typed_router_test.dart';

import '../support/back_fixtures.dart' show predictiveBackTheme;
import '../support/split_fixtures.dart';

void main() {
  for (final (form, width) in [('wide', wideWidth), ('narrow', narrowWidth)]) {
    testWidgets(
      '$form: a refusing PopScope in a detail blocks back and gestures',
      (tester) async {
        final log = ScreenLog();
        final router = await pumpSplitApp(
          tester,
          user1,
          width: width,
          routes: [
            usersSplit(log, userNode: userScreenNode(log, canPop: false)),
          ],
          theme: predictiveBackTheme,
        );

        await tester.systemBack();
        await tester.predictiveBack();

        expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
        expect(find.text('User u1 body'), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );

    testWidgets('$form: a refusing PopScope in the list blocks back on the '
        'list alone, not over a detail', (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        account,
        width: width,
        routes: [accountNode(log), usersSplit(log, usersCanPop: false)],
      );
      await settleAfter(tester, () => router.push(users).ignore());
      await settleAfter(tester, () => router.push(user1).ignore());
      expect(
        router.state.toString(),
        'AccountRoute() > [UsersRoute() > UserRoute(u1)]',
      );

      await tester.systemBack();
      expect(router.state.toString(), 'AccountRoute() > [UsersRoute()]');

      await tester.systemBack();
      expect(router.state.toString(), 'AccountRoute() > [UsersRoute()]');
      expect(find.text('Users body'), findsOneWidget);
    });

    testWidgets('$form: a dialog over a detail closes first', (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        user1,
        width: width,
        routes: [usersSplit(log)],
      );
      showDialog<void>(
        context: tester.element(find.text('User u1 body')),
        builder: (context) => const Dialog(child: Text('Dialog')),
      ).ignore();
      await tester.pumpAndSettle();

      await tester.systemBack();

      expect(find.text('Dialog'), findsNothing);
      expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
    });
  }

  testWidgets(
    'wide: a refusing PopScope in a detail blocks the iOS swipe',
    (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        user1,
        routes: [usersSplit(log, userNode: userScreenNode(log, canPop: false))],
        theme: predictiveBackTheme,
      );

      await tester.dragFrom(
        const Offset(wideWidth / 2 + 5, 300),
        const Offset(500, 0),
      );
      await tester.pumpAndSettle();

      expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
