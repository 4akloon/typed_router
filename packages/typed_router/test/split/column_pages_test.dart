// Side by side, every column is a page of its own: its back button, its
// PopScope and Navigator.pop work natively; the back gesture belongs to the
// deepest column (spec 030, decisions 7, 10, 11).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router_test/typed_router_test.dart';

import '../support/back_fixtures.dart' show predictiveBackTheme;
import '../support/operation_fixtures.dart' show ResultProbe;
import '../support/split_fixtures.dart';

Finder _backButtonOf(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(AppBar)),
  matching: find.byType(BackButton),
);

void main() {
  testWidgets('the first column has no back button, the others have one', (
    tester,
  ) async {
    await pumpSplitApp(
      tester,
      games1,
      width: widestWidth,
      routes: [usersSplit(ScreenLog())],
    );

    expect(_backButtonOf('Users'), findsNothing);
    expect(_backButtonOf('User u1'), findsOneWidget);
    expect(_backButtonOf('Games u1'), findsOneWidget);
  });

  testWidgets('the back button of a middle column closes it and the columns '
      'right of it', (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      user1,
      width: widestWidth,
      routes: [usersSplit(log)],
    );
    final games = ResultProbe(router.push(games1));
    await tester.pumpAndSettle();

    await tester.tap(_backButtonOf('User u1'));
    await tester.pumpAndSettle();

    expect(router.state.toString(), '[UsersRoute()]');
    expect(games.completions, [null]);
    expect(find.text('Pick a user'), findsOneWidget);
    expect(log.created['Users'], 1);
  });

  testWidgets('Navigator.pop in a middle column closes it and the columns '
      'right of it', (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      games1,
      width: widestWidth,
      routes: [usersSplit(log)],
    );

    Navigator.of(tester.element(find.text('User u1 body'))).pop();
    await tester.pumpAndSettle();

    expect(router.state.toString(), '[UsersRoute()]');
  });

  testWidgets('a refusing PopScope in a middle column keeps it open', (
    tester,
  ) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      games1,
      width: widestWidth,
      routes: [usersSplit(log, userNode: userScreenNode(log, canPop: false))],
    );

    await tester.tap(_backButtonOf('User u1'));
    await tester.pumpAndSettle();

    expect(
      router.state.toString(),
      '[UsersRoute() > UserRoute(u1) > UserGamesRoute(u1)]',
    );
  });

  testWidgets(
    'the back gesture belongs to the deepest column',
    (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        games1,
        width: widestWidth,
        routes: [usersSplit(log)],
        theme: predictiveBackTheme,
      );

      await tester.predictiveBack();

      expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'the iOS swipe in a middle column does nothing',
    (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        games1,
        width: widestWidth,
        routes: [usersSplit(log)],
        theme: predictiveBackTheme,
      );

      await tester.dragFrom(
        const Offset(widestWidth / 3 + 5, 300),
        const Offset(400, 0),
      );
      await tester.pumpAndSettle();

      expect(
        router.state.toString(),
        '[UsersRoute() > UserRoute(u1) > UserGamesRoute(u1)]',
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
