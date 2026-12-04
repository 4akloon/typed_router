// Predictive back and the iOS swipe pop the top detail and show what lies
// under it: the placeholder side by side, the list stacked (spec 030,
// behaviours 21–23).

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router_test/typed_router_test.dart';

import '../support/back_fixtures.dart' show predictiveBackTheme;
import '../support/split_fixtures.dart';

bool _isOnScreen(String text) =>
    find.text(text, skipOffstage: true).evaluate().isNotEmpty;

void main() {
  for (final (form, width, under) in [
    ('wide', wideWidth, 'Pick a user'),
    ('narrow', narrowWidth, 'Users body'),
  ]) {
    testWidgets(
      '$form: predictive back on the first detail shows $under under it',
      (tester) async {
        final log = ScreenLog();
        final router = await pumpSplitApp(
          tester,
          user1,
          width: width,
          routes: [usersSplit(log)],
          theme: predictiveBackTheme,
        );
        final listRect = width == wideWidth
            ? tester.getRect(find.byType(UsersScreen))
            : null;
        expect(_isOnScreen(under), isFalse);

        final gesture = await tester.startPredictiveBack();
        await gesture.moveTo(0.5);
        expect(_isOnScreen(under), isTrue);
        if (listRect != null) {
          expect(tester.getRect(find.byType(UsersScreen)), listRect);
        }
        await gesture.commit();

        expect(router.state.toString(), '[UsersRoute()]');
        expect(_isOnScreen(under), isTrue);
        expect(log.created['Users'], 1);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );

    testWidgets(
      '$form: a cancelled predictive back changes nothing',
      (tester) async {
        final log = ScreenLog();
        final router = await pumpSplitApp(
          tester,
          user1,
          width: width,
          routes: [usersSplit(log)],
          theme: predictiveBackTheme,
        );

        final gesture = await tester.startPredictiveBack();
        await gesture.moveTo(0.5);
        await gesture.cancel();

        expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
        expect(_isOnScreen('User u1 body'), isTrue);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  }

  testWidgets(
    'wide: the iOS swipe from the detail pane edge pops the top detail',
    (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        user1,
        routes: [usersSplit(log)],
        theme: predictiveBackTheme,
      );
      final listRect = tester.getRect(find.byType(UsersScreen));
      const paneLeft = wideWidth / 2;

      final swipe = await tester.startGesture(const Offset(paneLeft + 5, 300));
      await swipe.moveBy(const Offset(200, 0));
      await tester.pump();
      expect(_isOnScreen('Pick a user'), isTrue);
      expect(tester.getRect(find.byType(UsersScreen)), listRect);
      await swipe.moveBy(const Offset(300, 0));
      await swipe.up();
      await tester.pumpAndSettle();

      expect(router.state.toString(), '[UsersRoute()]');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'narrow: the iOS swipe from the screen edge pops the top detail',
    (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        user1,
        width: narrowWidth,
        routes: [usersSplit(log)],
        theme: predictiveBackTheme,
      );

      await tester.iosEdgeSwipe();

      expect(router.state.toString(), '[UsersRoute()]');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'predictive back on the list alone closes a split pushed over another '
    'page',
    (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        account,
        routes: [accountNode(log), usersSplit(log)],
        theme: predictiveBackTheme,
      );
      await settleAfter(tester, () => router.push(users).ignore());

      await tester.predictiveBack();

      expect(router.state.toString(), 'AccountRoute()');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
