// Edges the review of 030 found: a middle column with onExit, a focused
// field on a page the stack covers, a sheet open while the split narrows.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/split_fixtures.dart';

Finder _backButtonOf(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(AppBar)),
  matching: find.byType(BackButton),
);

void main() {
  for (final answer in [true, false]) {
    testWidgets('the back button of a middle column asks its onExit, which '
        'answers $answer', (tester) async {
      final log = ScreenLog();
      var asked = 0;
      final router = await pumpSplitApp(
        tester,
        games1,
        width: widestWidth,
        routes: [
          usersSplit(
            log,
            userNode: userScreenNode(
              log,
              onExit: (context, user, target) {
                asked++;
                return answer;
              },
            ),
          ),
        ],
      );

      await tester.tap(_backButtonOf('User u1'));
      await tester.pumpAndSettle();

      expect(asked, 1);
      expect(
        router.state.toString(),
        answer
            ? '[UsersRoute()]'
            : '[UsersRoute() > UserRoute(u1) > UserGamesRoute(u1)]',
      );
    });
  }

  testWidgets('narrowing moves focus off a page the stack covers to the top', (
    tester,
  ) async {
    final log = ScreenLog();
    await pumpSplitApp(tester, user1, routes: [usersSplit(log)]);
    await tester.enterText(
      find.byKey(const ValueKey('Users field')),
      'search',
    );

    await resizeTo(tester, narrowWidth);
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    final focused = FocusManager.instance.primaryFocus?.context;
    expect(
      focused == null ||
          find
              .ancestor(
                of: find.byElementPredicate((element) => element == focused),
                matching: find.byType(UsersScreen),
              )
              .evaluate()
              .isEmpty,
      isTrue,
    );
    await resizeTo(tester, wideWidth);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('Users field')))
          .controller
          ?.text,
      'search',
    );
    expect(log.created, {'Users': 1, 'User u1': 1});
  });

  testWidgets('a sheet open while the split narrows closes and the covered '
      'pages land safely', (tester) async {
    final log = ScreenLog();
    await pumpSplitApp(tester, user1, routes: [usersSplit(log)]);
    await tester.enterText(find.byKey(const ValueKey('Users field')), 'x');
    showModalBottomSheet<void>(
      context: tester.element(find.text('User u1 body')),
      builder: (context) => const SizedBox(height: 100, child: Text('Sheet')),
    ).ignore();
    await tester.pumpAndSettle();

    await resizeTo(tester, narrowWidth);
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    expect(find.text('Sheet'), findsNothing);
    expect(find.text('User u1 body'), findsOneWidget);
  });
}
