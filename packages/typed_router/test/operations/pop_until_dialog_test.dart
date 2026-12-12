// router.popUntil closes the routes without a page above the page it keeps,
// in its navigator and the ones around it, as Navigator.popUntil and the
// router's pop close a dialog.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_fixtures.dart';
import '../support/exit_fixtures.dart';
import '../support/observer_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/shell_fixtures.dart';
import '../support/tree_fixtures.dart';

/// A dialog over the screen showing [text], in the root navigator when
/// [useRootNavigator].
Future<ResultProbe<String>> _dialogOver(
  WidgetTester tester,
  String text, {
  bool useRootNavigator = false,
}) async {
  final dialog = ResultProbe(
    showGeneralDialog<String>(
      context: tester.element(find.text(text)),
      useRootNavigator: useRootNavigator,
      pageBuilder: (context, animation, secondaryAnimation) =>
          const Text('Dialog'),
    ),
  );
  await tester.pumpAndSettle();
  return dialog;
}

void main() {
  testWidgets('popUntil that keeps the top page closes the dialog above it', (
    tester,
  ) async {
    final router = appRouter(room7);
    await pumpWidgetsRouter(tester, router);
    final dialog = await _dialogOver(tester, 'Room 7');

    router.popUntil((route) => route is RoomRoute);
    await tester.pumpAndSettle();

    expect(dialog.completions, [null]);
    expect(find.text('Dialog'), findsNothing);
    expect(router.state.routes, const [rooms, room7]);
  });

  testWidgets('popUntil closes a dialog above a page it removes with the '
      'page', (tester) async {
    final router = appRouter(room7);
    await pumpWidgetsRouter(tester, router);
    final dialog = await _dialogOver(tester, 'Room 7');

    router.popUntil((route) => route is RoomsRoute);
    await tester.pumpAndSettle();

    expect(dialog.completions, [null]);
    expect(router.state.routes, const [rooms]);
    expect(find.text('Rooms'), findsOneWidget);
  });

  testWidgets('popUntil closes a dialog of the root navigator above the shell '
      'it returns to', (tester) async {
    final router = await pumpShellApp(tester, user1);
    final dialog = await _dialogOver(
      tester,
      'User u1',
      useRootNavigator: true,
    );

    router.popUntil((route) => route is UsersRoute);
    await tester.pumpAndSettle();

    expect(dialog.completions, [null]);
    expect(find.text('Dialog'), findsNothing);
    expect(router.state.routes, const [users]);
  });

  testWidgets('a dialog shown right after popUntil stays open', (
    tester,
  ) async {
    final router = await pumpShellApp(tester, user1);
    final usersContext = tester.element(
      find.text('Users', skipOffstage: false),
    );

    router.popUntil((route) => route is UsersRoute);
    final dialog = ResultProbe(
      showGeneralDialog<String>(
        context: usersContext,
        useRootNavigator: true,
        pageBuilder: (context, animation, secondaryAnimation) =>
            const Text('Done'),
      ),
    );
    await tester.pumpAndSettle();

    expect(dialog.isCompleted, isFalse);
    expect(find.text('Done'), findsOneWidget);
    expect(router.state.routes, const [users]);
  });

  testWidgets('a refused popUntil leaves the dialog open', (tester) async {
    final log = ExitLog()..answer = (route) => false;
    final router = await pumpExitApp(tester, log);
    final dialog = await _dialogOver(tester, 'Room 7');

    router.popUntil((route) => route is RoomsRoute);
    await tester.pumpAndSettle();

    expect(dialog.isCompleted, isFalse);
    expect(find.text('Dialog'), findsOneWidget);
    expect(router.state.routes, const [rooms, room7]);
  });

  testWidgets('navigator observers hear the dialog popUntil closes popped', (
    tester,
  ) async {
    final observer = RemovalLog();
    final router = await pumpObserved(tester, appRoutes, room7, observer);
    await _dialogOver(tester, 'Room 7');
    observer.events.clear();

    router.popUntil((route) => route is RoomRoute);
    await tester.pumpAndSettle();

    expect(observer.events, ['pop pageless']);
  });
}
