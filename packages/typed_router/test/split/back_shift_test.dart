// Back on the top of three pages shifts the columns back: the gesture
// shows the placeholder of the level under the top, or a blank page
// without one (spec 030, behaviours 21, 23).

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router_test/typed_router_test.dart';

import '../support/back_fixtures.dart' show predictiveBackTheme;
import '../support/split_fixtures.dart';

bool _isOnScreen(String text) =>
    find.text(text, skipOffstage: true).evaluate().isNotEmpty;

void main() {
  testWidgets(
    'wide: predictive back on the games shows the placeholder of the user',
    (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        games1,
        routes: [
          usersSplit(log, userNode: userScreenNode(log, hasPlaceholder: true)),
        ],
        theme: predictiveBackTheme,
      );
      final leftRect = tester.getRect(find.text('User u1 body'));

      final gesture = await tester.startPredictiveBack();
      await gesture.moveTo(0.5);
      expect(_isOnScreen('Pick a section'), isTrue);
      expect(tester.getRect(find.text('User u1 body')), leftRect);
      await gesture.commit();

      expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
      expect(_isOnScreen('Pick a section'), isTrue);
      expect(tester.getRect(find.text('User u1 body')), leftRect);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'wide: back over a level without a placeholder brings its screen back to '
    'the navigator',
    (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        games1,
        routes: [usersSplit(log)],
        theme: predictiveBackTheme,
      );

      await tester.predictiveBack();

      expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
      expect(find.text('User u1 body').hitTestable(), findsOneWidget);
      expect(find.text('Users body').hitTestable(), findsOneWidget);
      expect(log.created['User u1'], 1);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
