// The page of a pushed route has a Route of the route's result type; a route
// opened by go, and a page updated in place, take any result.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/operation_fixtures.dart';
import '../support/result_fixtures.dart';

void main() {
  testWidgets('a route opened by go takes any result on both paths', (
    tester,
  ) async {
    final router = await pumpNotes(tester);
    router.go(roomNote);
    await tester.pumpAndSettle();

    router.pop(42);
    await tester.pumpAndSettle();
    expect(router.state.routes, const [rooms]);

    router.go(roomNote);
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('$roomNote'))).pop(42);
    await tester.pumpAndSettle();
    expect(router.state.routes, const [rooms]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a pushed route gets a Route of its result type, a route opened '
      'by go a Route of Object?', (tester) async {
    final router = await pumpNotes(tester);
    router.push(editNote);
    await tester.pumpAndSettle();
    expect(routeShowing(tester, editNote), isA<Route<String>>());

    router.go(roomNote);
    await tester.pumpAndSettle();
    expect(routeShowing(tester, roomNote), isNot(isA<Route<String>>()));
  });

  testWidgets('replace in place of a page opened by go keeps the page: '
      'router.pop checks the type, Navigator.pop closes with null as before', (
    tester,
  ) async {
    final router = await pumpNotes(tester);
    router.go(roomNote);
    await tester.pumpAndSettle();
    final pageBefore = routeShowing(tester, roomNote);

    final note = ResultProbe(router.replace(roomNote));
    await tester.pumpAndSettle();
    expect(routeShowing(tester, roomNote), same(pageBefore));
    expect(() => router.pop(42), throwsArgumentError);

    Navigator.of(tester.element(find.text('$roomNote'))).pop(42);
    await tester.pumpAndSettle();
    expect(router.state.routes, const [rooms]);
    expect(note.completions, [null]);
    expect(tester.takeException(), isArgumentError);
  });

  testWidgets('replace of a pushed page with a route of another result type '
      'makes a new page of that type', (tester) async {
    final router = await pumpNotes(tester);
    router.push(roomNote).ignore();
    await tester.pumpAndSettle();

    final room = ResultProbe(router.replace(room7));
    await tester.pumpAndSettle();
    router.pop(5);
    await tester.pumpAndSettle();

    expect(router.state.routes, const [rooms]);
    expect(room.isCompleted, isTrue);
    expect(tester.takeException(), isNull);
  });
}
