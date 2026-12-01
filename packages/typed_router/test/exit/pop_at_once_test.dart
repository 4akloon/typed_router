// router.pop of a page with an onExit that answers later: the navigator takes
// the page off when the answer comes, at once.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_fixtures.dart';
import '../support/exit_fixtures.dart';
import '../support/operation_fixtures.dart';

void main() {
  testWidgets('router.pop waits for a Future onExit, then pops through the '
      'navigator', (tester) async {
    final log = ExitLog();
    final router = await pumpExitApp(tester, log);
    final answer = log.answerLater();

    router.pop();
    await tester.pump();
    expect(router.state.routes, const [rooms, room7]);
    expect(isCurrent(tester, 'Room 7'), isTrue);

    answer.complete(true);
    await Future<void>.value();

    expect(router.state.routes, const [rooms]);
    expect(isCurrent(tester, 'Rooms'), isTrue);
  });

  testWidgets('router.pop refused by a Future onExit keeps the page', (
    tester,
  ) async {
    final log = ExitLog();
    final router = await pumpExitApp(tester, log);
    final answer = log.answerLater();

    router.pop();
    answer.complete(false);
    await tester.pumpAndSettle();

    expect(router.state.routes, const [rooms, room7]);
    expect(isCurrent(tester, 'Room 7'), isTrue);
  });

  testWidgets('router.pop whose page closes something of its own while '
      'onExit waits keeps the page and records no result', (tester) async {
    final log = ExitLog();
    final router = await pumpExitApp(tester, log);
    final note = ResultProbe(router.push(editNote));
    await tester.pumpAndSettle();
    final answer = log.answerLater();

    router.pop('saved');
    ModalRoute.of(
      tester.element(find.text('Edit note')),
    )?.addLocalHistoryEntry(LocalHistoryEntry());
    answer.complete(true);
    await tester.pumpAndSettle();
    expect(router.state.routes, const [rooms, room7, editNote]);

    log.answer = (route) => true;
    router.go(rooms);
    await tester.pumpAndSettle();
    expect(note.completions, [null]);
  });
}
