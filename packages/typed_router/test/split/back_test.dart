// Back pops the top route of the one stack in both forms (spec 030,
// behaviours 19, 20, 24).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router_test/typed_router_test.dart';

import '../support/split_fixtures.dart';

bool _isOnScreen(String text) =>
    find.text(text).hitTestable().evaluate().isNotEmpty;

Finder _backButtonOf(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(AppBar)),
  matching: find.byType(BackButton),
);

void main() {
  for (final (form, width, underFirstDetail) in [
    ('wide', wideWidth, 'Pick a user'),
    ('narrow', narrowWidth, 'Users body'),
  ]) {
    testWidgets('$form: system back pops the deepest detail, then the first', (
      tester,
    ) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        games1,
        width: width,
        routes: [usersSplit(log)],
      );

      await tester.systemBack();
      expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
      expect(_isOnScreen('User u1 body'), isTrue);

      await tester.systemBack();
      expect(router.state.toString(), '[UsersRoute()]');
      expect(_isOnScreen(underFirstDetail), isTrue);
      expect(log.created['Users'], 1);
    });

    testWidgets('$form: system back on the list alone leaves the app', (
      tester,
    ) async {
      final platform = PlatformNavigationLog(tester);
      final log = ScreenLog();
      await pumpSplitApp(
        tester,
        users,
        width: width,
        routes: [usersSplit(log)],
      );

      await tester.systemBack();

      expect(platform.closedApp, isTrue);
    });

    testWidgets('$form: system back on the list alone closes a split pushed '
        'over another page', (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        account,
        width: width,
        routes: [accountNode(log), usersSplit(log)],
      );
      await settleAfter(tester, () => router.push(users).ignore());
      expect(router.state.toString(), 'AccountRoute() > [UsersRoute()]');

      await tester.systemBack();

      expect(router.state.toString(), 'AccountRoute()');
      expect(_isOnScreen('Account body'), isTrue);
    });

    testWidgets('$form: the first detail has a back button that pops it', (
      tester,
    ) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        user1,
        width: width,
        routes: [usersSplit(log)],
      );
      expect(_backButtonOf('User u1'), findsOneWidget);

      await tester.tap(_backButtonOf('User u1'));
      await tester.pumpAndSettle();

      expect(router.state.toString(), '[UsersRoute()]');
    });
  }

  testWidgets('wide: the list of a split that is the first page has no back '
      'button', (tester) async {
    final log = ScreenLog();
    await pumpSplitApp(tester, user1, routes: [usersSplit(log)]);

    expect(_backButtonOf('Users'), findsNothing);
  });
}
