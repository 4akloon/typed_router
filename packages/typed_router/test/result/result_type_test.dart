// A result of another type, on router.pop and on Navigator.pop alike: an
// error before anything changes, as Navigator and go_router.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/operation_fixtures.dart';
import '../support/result_fixtures.dart';

void main() {
  testWidgets('router.pop with a result of another type throws before '
      'anything changes', (tester) async {
    final router = await pumpNotes(tester);
    final note = ResultProbe(router.push(editNote));
    await tester.pumpAndSettle();
    final stateBefore = router.state;

    expect(
      () => router.pop(42),
      throwsA(
        isA<ArgumentError>().having(
          (error) => error.message,
          'message',
          allOf(contains('EditNoteRoute'), contains('String'), contains('int')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(router.state, stateBefore);
    expect(note.isCompleted, isFalse);
    expect(find.text('$editNote'), findsOneWidget);
  });

  testWidgets('Navigator.pop with a result of another type throws before the '
      'page leaves, and back closes it with null', (tester) async {
    final router = await pumpNotes(tester);
    final note = ResultProbe(router.push(editNote));
    await tester.pumpAndSettle();
    final navigator = Navigator.of(tester.element(find.text('$editNote')));
    Object? thrown;

    try {
      navigator.pop(42);
    } on Object catch (error) {
      thrown = error;
    }
    await tester.pumpAndSettle();

    expect(thrown, isA<FlutterError>());
    expect(router.state.routes, const [rooms, editNote]);
    expect(note.isCompleted, isFalse);
    expect(find.text('$editNote'), findsOneWidget);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(router.state.routes, const [rooms]);
    expect(note.completions, [null]);
  }, skip: navigatorLockedAfterResultTypeError);

  testWidgets('a void route takes any result', (tester) async {
    final router = await pumpNotes(tester);
    final room = ResultProbe(router.push(room7));
    await tester.pumpAndSettle();

    Navigator.of(tester.element(find.text('$room7'))).pop(42);
    await tester.pumpAndSettle();

    expect(router.state.routes, const [rooms]);
    expect(room.isCompleted, isTrue);
    expect(tester.takeException(), isNull);
  });
}
