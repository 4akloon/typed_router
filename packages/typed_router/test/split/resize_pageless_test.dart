// A change of form moves the pages into other navigators: the pageless
// routes of the old ones close with null, a frame later; a dialog on the
// root navigator stays (spec 030, decision 14; behaviour 14).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/split_fixtures.dart';

/// Whether a route opened by a test has completed.
class _Completion {
  bool isComplete = false;

  void track(Future<void> result) => result.then((_) => isComplete = true);
}

_Completion _dialogFrom(
  WidgetTester tester,
  String text, {
  required bool useRootNavigator,
}) => _Completion()
  ..track(
    showDialog<void>(
      context: tester.element(find.text(text)),
      useRootNavigator: useRootNavigator,
      builder: (context) => const Dialog(child: Text('Dialog')),
    ),
  );

void main() {
  testWidgets('a sheet opened in a column closes with null when the split '
      'becomes a stack, a frame later', (tester) async {
    final log = ScreenLog();
    await pumpSplitApp(tester, user1, routes: [usersSplit(log)]);
    final sheet = _Completion()
      ..track(
        showModalBottomSheet<void>(
          context: tester.element(find.text('User u1 body')),
          builder: (context) =>
              const SizedBox(height: 200, child: Text('Sheet')),
        ),
      );
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(narrowWidth, 800);
    await tester.pump();
    expect(find.text('Users body'), findsOneWidget);
    await tester.pumpAndSettle();

    expect(find.text('Sheet'), findsNothing);
    expect(sheet.isComplete, isTrue);
    expect(find.text('Users body'), findsNothing);
    expect(log.disposed, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a dialog opened in the stack closes with null when the split '
      'widens', (tester) async {
    final log = ScreenLog();
    await pumpSplitApp(
      tester,
      users,
      width: narrowWidth,
      routes: [usersSplit(log)],
    );
    final dialog = _dialogFrom(tester, 'Users body', useRootNavigator: false);
    await tester.pumpAndSettle();

    await resizeTo(tester, wideWidth);

    expect(find.text('Dialog'), findsNothing);
    expect(dialog.isComplete, isTrue);
    expect(log.created, {'Users': 1});
  });

  testWidgets('a dialog on the root navigator survives the change of form', (
    tester,
  ) async {
    final log = ScreenLog();
    await pumpSplitApp(tester, user1, routes: [usersSplit(log)]);
    final dialog = _dialogFrom(tester, 'User u1 body', useRootNavigator: true);
    await tester.pumpAndSettle();

    await resizeTo(tester, narrowWidth);
    expect(find.text('Dialog'), findsOneWidget);
    await resizeTo(tester, wideWidth);
    expect(find.text('Dialog'), findsOneWidget);
    expect(dialog.isComplete, isFalse);
  });
}
