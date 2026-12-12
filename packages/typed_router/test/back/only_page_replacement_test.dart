// A native replacement of the router's only page with a route without a
// page is an error of the app, as a native pop of it: debug reports it, and
// names the replacement; the page stays, made anew.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_fixtures.dart';
import '../support/only_page_pop_error.dart';
import '../support/operation_fixtures.dart';
import '../support/tabs_fixtures.dart';

/// The error debug reports when a navigator replaces the only page.
final Matcher _replacementError = isA<FlutterError>().having(
  (error) => error.message,
  'message',
  allOf(
    contains('replaced its only page'),
    contains('Navigator.pushReplacement'),
    isNot(contains('Navigator.pop on it')),
    isNot(contains('pushAndRemoveUntil')),
  ),
);

PageRouteBuilder<void> _replacement() => PageRouteBuilder<void>(
  pageBuilder: (context, animation, secondaryAnimation) =>
      const Text('Replacement'),
);

void main() {
  testWidgets('a native pushReplacement of the only root page is reported as '
      'a replacement and keeps the page', (tester) async {
    final router = appRouter(rooms);
    await pumpWidgetsRouter(tester, router);

    final replaced = ResultProbe(
      Navigator.of(
        tester.element(find.text('Rooms')),
      ).pushReplacement(_replacement()),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), _replacementError);
    expect(router.state.routes, const [rooms]);
    expect(find.text('Rooms'), findsOneWidget);
    expect(find.text('Replacement', skipOffstage: false), findsNothing);
    expect(router.navigator?.canPop(), isFalse);
    expect(replaced.completions, [null]);
  });

  testWidgets('a native pushReplacement of a tab root is reported as a '
      'replacement when the tabs are the only page', (tester) async {
    final router = await pumpTabsApp(tester, rooms);

    Navigator.of(
      tester.element(find.text('Rooms')),
    ).pushReplacement(_replacement()).ignore();
    await tester.pumpAndSettle();

    expect(tester.takeException(), _replacementError);
    expect(router.state.toString(), '{*RoomsBranch: [RoomsRoute()]}');
    expect(find.text('Rooms'), findsOneWidget);
    expect(find.text('Replacement', skipOffstage: false), findsNothing);
  });

  testWidgets('a native pop after a replacement of the only page is reported '
      'as a pop', (tester) async {
    final router = appRouter(rooms);
    await pumpWidgetsRouter(tester, router);
    Navigator.of(
      tester.element(find.text('Rooms')),
    ).pushReplacement(_replacement()).ignore();
    await tester.pumpAndSettle();
    tester.takeException();

    Navigator.of(tester.element(find.text('Rooms'))).pop();
    await tester.pumpAndSettle();

    expect(tester.takeException(), onlyPagePopError);
    expect(router.state.routes, const [rooms]);
  });
}
