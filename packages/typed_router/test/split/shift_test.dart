// Side by side, the columns change at once on a push, a pop and a change
// of width; narrow, pages keep their transitions (spec 030, behaviour 11).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/split_fixtures.dart';

/// The left edge of the screen showing [text].
double _leftOf(WidgetTester tester, String text) => tester
    .getTopLeft(
      find.ancestor(of: find.text(text), matching: find.byType(LoggedScreen)),
    )
    .dx;

/// Pumps the rest of a shift frame by frame, failing on any exception.
Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 30; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
  }
}

void main() {
  const half = wideWidth / 2;

  testWidgets('a push and a pop change the columns at once', (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(tester, user1, routes: [usersSplit(log)]);

    router.push(games1).ignore();
    await tester.pump();
    expect(_leftOf(tester, 'User u1 body'), 0);
    expect(_leftOf(tester, 'Games u1 body'), half);
    expect(find.text('Users body').hitTestable(), findsNothing);

    router.pop();
    await tester.pump();
    expect(_leftOf(tester, 'Users body'), 0);
    expect(_leftOf(tester, 'User u1 body'), half);
    await _settle(tester);
    expect(log.disposed, {'Games u1': 1});
  });

  for (final (form, width, isInstant) in [
    ('wide', wideWidth, true),
    ('narrow', narrowWidth, false),
  ]) {
    testWidgets(
      '$form: a pushed page ${isInstant ? 'appears at once, the '
                'row sliding instead' : 'enters with its transition'}',
      (
        tester,
      ) async {
        final log = ScreenLog();
        final router = await pumpSplitApp(
          tester,
          user1,
          width: width,
          routes: [usersSplit(log)],
        );

        router.push(games1).ignore();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));

        final games = ModalRoute.of(
          tester.element(find.text('Games u1 body', skipOffstage: false)),
        );
        expect(games?.animation?.value, isInstant ? 1 : lessThan(1));
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets('a change of width moves the window without a slide', (
    tester,
  ) async {
    final log = ScreenLog();
    await pumpSplitApp(
      tester,
      games1,
      width: narrowWidth,
      routes: [usersSplit(log)],
    );

    tester.view.physicalSize = const Size(wideWidth, 800);
    await tester.pump();

    expect(_leftOf(tester, 'User u1 body'), lessThan(wideWidth / 2));
    expect(
      _leftOf(tester, 'Games u1 body'),
      greaterThanOrEqualTo(wideWidth / 2),
    );
  });
}
