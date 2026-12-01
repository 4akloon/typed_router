// replace and pushReplacement end the same whether or not entries lie under
// the top one.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/editor_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';

void main() {
  final saves = <String>[];
  EditorRoute editor(String name) => EditorRoute(1, () => saves.add(name));
  setUp(saves.clear);

  testWidgets('replace with an equal route on the only entry keeps the page '
      'and shows the new value', (tester) async {
    final first = editor('a');
    final router = await pumpEditor(tester, first);
    final stateBefore = editorState(tester);
    final pageKeyBefore =
        (pageShowing(tester, 'Editor 1') as Page<Object?>?)?.key;

    final second = editor('b');
    router.replace(second);
    await tester.pump();

    expect(editorState(tester), same(stateBefore));
    expect(
      pageShowing(tester, 'Editor 1'),
      isA<Page<Object?>>().having((page) => page.key, 'key', pageKeyBefore),
    );
    expect(router.state.top, same(second));
    await tester.tap(find.text('Editor 1'));
    expect(saves, ['b']);
  });

  testWidgets('pushReplacement with an equal route on the only entry makes a '
      'new page with the new value', (tester) async {
    final router = await pumpEditor(tester, editor('a'));
    final stateBefore = editorState(tester);

    final second = editor('b');
    router.pushReplacement(second);
    await tester.pumpAndSettle();

    expect(editorState(tester), isNot(same(stateBefore)));
    expect(router.state.top, same(second));
    await tester.tap(find.text('Editor 1'));
    expect(saves, ['b']);
  });

  testWidgets('replace and pushReplacement end the same with entries below', (
    tester,
  ) async {
    final router = await pumpEditor(tester, rooms);
    router.push(editor('a'));
    await tester.pumpAndSettle();
    final stateBefore = editorState(tester);

    final second = editor('b');
    router.replace(second);
    await tester.pumpAndSettle();
    expect(editorState(tester), same(stateBefore));
    expect(router.state.top, same(second));

    final third = editor('c');
    router.pushReplacement(third);
    await tester.pumpAndSettle();
    expect(editorState(tester), isNot(same(stateBefore)));
    expect(router.state.top, same(third));
    expect(router.state.routes, [rooms, third]);
  });

  testWidgets('replace on the only entry builds the ancestors of a parented '
      'route', (tester) async {
    final router = await pumpEditor(tester, editNote);

    router.replace(room7);
    await tester.pumpAndSettle();

    expect(router.state.routes, const [rooms, room7]);
    expect(find.text('Room 7'), findsOneWidget);
  });

  testWidgets('replace on the only entry with a route whose ancestors hold it '
      'keeps that entry apart', (tester) async {
    final router = await pumpEditor(tester, rooms);

    router.replace(room7);
    await tester.pumpAndSettle();

    expect(router.state.routes, const [rooms, room7]);
    expect(find.text('Room 7'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('replace on the only entry with a route whose parent is built '
      'anew equal to it keeps that entry apart', (tester) async {
    final router = TypedRouter(
      routes: [
        RouteNode<EditorRoute>(
          build: (context, editor) => Text('Folder ${editor.id}'),
          children: [
            RouteNode<RoomRoute>(
              build: (context, room) => Text('Room ${room.id.value}'),
            ).withParent((RoomRoute room) => EditorRoute(room.id.value, () {})),
          ],
        ),
      ],
      initialRoute: EditorRoute(7, () {}),
      pageFactory: const TestPageFactory(),
    );
    addTearDown(router.dispose);
    await pumpWidgetsRouter(tester, router);

    router.replace(room7);
    await tester.pumpAndSettle();

    expect(router.state.routes, [isA<EditorRoute>(), room7]);
    expect(find.text('Room 7'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
