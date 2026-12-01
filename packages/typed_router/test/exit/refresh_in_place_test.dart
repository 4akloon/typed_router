// An entry that go only gives a new value keeps its page and does not leave:
// its onExit is not asked. replace with an equal route still is.

import 'package:flutter_test/flutter_test.dart';

import '../support/editor_fixtures.dart';
import '../support/exit_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';

void main() {
  testWidgets('an update in place by go does not ask onExit, replace with an '
      'equal route does', (tester) async {
    final asked = <EditorRoute>[];
    final router = await pumpEditor(
      tester,
      EditorRoute(1, () {}),
      onExit: (context, editor, target) {
        asked.add(editor);
        return true;
      },
    );
    final first = router.state.top;

    router.go(EditorRoute(1, () {}));
    await tester.pumpAndSettle();
    expect(asked, isEmpty);

    final second = router.state.top;
    router.replace(EditorRoute(1, () {}));
    await tester.pumpAndSettle();
    expect(asked, [same(second)]);
    expect(asked.single, isNot(same(first)));
  });

  testWidgets('a push awaiting an entry that go gives a new value keeps '
      'waiting', (tester) async {
    final router = await pumpEditor(tester, rooms);
    final room = ResultProbe(router.push(const RoomRoute(RoomId(7))));
    await tester.pumpAndSettle();

    // Built at runtime: an equal route that is not the same const value.
    final again = RoomRoute(RoomId(int.parse('7')));
    router.go(again);
    await tester.pumpAndSettle();

    expect(room.isCompleted, isFalse);
    expect(router.state.top, same(again));
    router.pop();
    await tester.pumpAndSettle();
    expect(room.completions, [null]);
  });

  testWidgets('a navigation after an update in place takes over the open '
      'onExit question instead of asking again', (tester) async {
    final log = ExitLog();
    final router = await pumpExitApp(tester, log);
    final answer = log.answerLater();

    router.pop();
    router.go(RoomRoute(RoomId(int.parse('7')))); // equal, not identical
    router.pop();
    answer.complete(true);
    await tester.pumpAndSettle();

    expect(log.asked, hasLength(1));
    expect(router.state.routes, const [rooms]);
  });
}
