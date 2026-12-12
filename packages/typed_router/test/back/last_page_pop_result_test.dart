// A native pop of the router's only page did not happen for the app: the
// push awaiting the page keeps waiting, without the popped result, and
// the app's observers hear it as a warning.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/only_page_pop_error.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/router_observer_fixtures.dart';
import '../support/shell_fixtures.dart';
import '../support/tabs_fixtures.dart';

void main() {
  testWidgets('the push awaiting the only page keeps waiting and gets no '
      'result of the native pop', (tester) async {
    final router = await pumpObservedApp(tester, RecordingObserver());
    final probe = ResultProbe<String>(router.pushReplacement(editNote));
    await tester.pumpAndSettle();

    Navigator.of(tester.element(find.text('Edit note'))).pop('typed');
    await tester.pumpAndSettle();
    expect(tester.takeException(), onlyPagePopError);

    expect(find.text('Edit note'), findsOneWidget);
    expect(probe.isCompleted, isFalse);

    unawaited(router.replace(rooms));
    await tester.pumpAndSettle();
    expect(probe.completions, [null]);
  });

  testWidgets('the observers hear a native pop of the only page', (
    tester,
  ) async {
    final observer = RecordingObserver();
    await pumpObservedApp(tester, observer);

    Navigator.of(tester.element(find.text('Rooms'))).pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), onlyPagePopError);

    expect(observer.warnings.whereType<LastPagePopWarning>(), [
      const LastPagePopWarning(rooms),
    ]);
  });

  testWidgets('an observer that navigates on the warning is not overwritten', (
    tester,
  ) async {
    late final TypedRouter router;
    final observer = _NavigatingObserver(() => router.go(room7));
    router = await pumpObservedApp(tester, observer);

    Navigator.of(tester.element(find.text('Rooms'))).pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), onlyPagePopError);

    expect(router.state.routes, const [rooms, room7]);
  });

  testWidgets('a tabs page popped as the only page: the push on screen keeps '
      'waiting, a push in a tab not on screen completes', (tester) async {
    final router = await pumpTabsApp(tester, friends);
    final hidden = ResultProbe(router.push(ann));
    await tester.pumpAndSettle();
    router.go(rooms);
    await tester.pumpAndSettle();
    final onScreen = ResultProbe(router.push(room7));
    await tester.pumpAndSettle();

    Navigator.of(tester.element(find.text('Tab 0'))).pop('popped');
    await tester.pumpAndSettle();
    expect(tester.takeException(), onlyPagePopError);

    expect(onScreen.isCompleted, isFalse);
    expect(hidden.completions, [null]);
    unawaited(router.replace(const AccountRoute()));
    await tester.pumpAndSettle();
    expect(onScreen.completions, [null]);
  });

  testWidgets('the root of a tab popped as the only page completes its push '
      'when it really leaves', (tester) async {
    final router = await pumpTabsApp(tester, ann);
    final probe = ResultProbe(router.push(const FriendRoute('bob')));
    await tester.pumpAndSettle();

    Navigator.of(tester.element(find.text('Tab 1'))).pop('popped');
    await tester.pumpAndSettle();
    expect(tester.takeException(), onlyPagePopError);

    expect(find.text('Tab 1'), findsOneWidget);
    expect(probe.isCompleted, isFalse);
    router.pop('done');
    await tester.pumpAndSettle();
    expect(probe.completions, ['done']);
  });

  for (final (name, pump, initial, text) in [
    ('tabs', pumpTabsApp, rooms, 'Rooms'),
    ('shell', pumpShellApp, users, 'Users'),
  ]) {
    testWidgets('a dialog in the $name page popped as the only page '
        'completes', (tester) async {
      await pump(tester, initial);
      final dialog = ResultProbe<Object?>(
        showGeneralDialog<Object?>(
          context: tester.element(find.text(text)),
          useRootNavigator: false,
          pageBuilder: (context, animation, secondary) => const Text('Dialog'),
        ),
      );
      await tester.pumpAndSettle();

      Navigator.of(tester.element(find.text(text)), rootNavigator: true).pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), onlyPagePopError);

      expect(dialog.completions, [null]);
    });
  }
}

/// Navigates when it hears a [LastPagePopWarning].
class _NavigatingObserver extends RecordingObserver {
  _NavigatingObserver(this._navigate);

  final void Function() _navigate;

  @override
  void didWarn(RouterWarning warning) {
    super.didWarn(warning);
    if (warning is LastPagePopWarning) _navigate();
  }
}
