// go to an equal route keeps the page and its State and shows the new value,
// as go_router's go to the same location gives the page the new extra.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/editor_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';

/// A folder whose open callback lies outside its fields; the parent of
/// [FileRoute], which hands it its own callback.
class FolderRoute extends TypedRoute<void> {
  const FolderRoute(this.onOpen);

  final void Function() onOpen;

  @override
  List<Object?> get fields => const [];
}

class FileRoute extends TypedRoute<void> {
  const FileRoute(this.onOpen);

  final void Function() onOpen;

  @override
  List<Object?> get fields => const [];
}

void main() {
  final saves = <String>[];
  EditorRoute editor(String name) => EditorRoute(1, () => saves.add(name));
  setUp(saves.clear);

  testWidgets('go to an equal route keeps the State and shows the new value', (
    tester,
  ) async {
    final router = await pumpEditor(tester, editor('a'));
    final stateBefore = editorState(tester);
    final notifications = NotificationCounter(router);

    final second = editor('b');
    router.go(second);
    await tester.pumpAndSettle();

    expect(editorState(tester), same(stateBefore));
    expect(router.state.top, same(second));
    expect(notifications.count, 1);
    await tester.tap(find.text('Editor 1'));
    expect(saves, ['b']);
  });

  testWidgets('a parent built by withParent takes the new value with its '
      'child', (tester) async {
    final opened = <String>[];
    FileRoute file(String name) => FileRoute(() => opened.add(name));
    final router = TypedRouter(
      routes: [
        RouteNode<FolderRoute>(
          build: (context, folder) => GestureDetector(
            onTap: folder.onOpen,
            child: const Text('Folder'),
          ),
          children: [
            RouteNode<FileRoute>(
              build: (context, file) => const Text('File'),
            ).withParent((file) => FolderRoute(file.onOpen)),
          ],
        ),
      ],
      initialRoute: file('a'),
      pageFactory: const TestPageFactory(),
    );
    addTearDown(router.dispose);
    await pumpWidgetsRouter(tester, router);

    router.go(file('b'));
    await tester.pumpAndSettle();

    final [folder as FolderRoute, child as FileRoute] = router.state.routes;
    expect(folder.onOpen, same(child.onOpen));
    final folderScreen = tester.widget<GestureDetector>(
      find.ancestor(
        of: find.text('Folder', skipOffstage: false),
        matching: find.byType(GestureDetector, skipOffstage: false),
      ),
    );
    folderScreen.onTap?.call();
    expect(opened, ['b']);
  });

  testWidgets('a re-check and a redirect to an equal route do the same', (
    tester,
  ) async {
    EditorRoute? noteGoesTo;
    final router = await pumpEditor(
      tester,
      editor('a'),
      redirect: (context, target) =>
          target.top is EditNoteRoute ? noteGoesTo : null,
    );
    final stateBefore = editorState(tester);
    router.push(editNote);
    await tester.pumpAndSettle();

    final second = noteGoesTo = editor('b');
    router.refresh();
    await tester.pumpAndSettle();
    expect(router.state.routes, [second]);
    expect(router.state.top, same(second));
    expect(editorState(tester), same(stateBefore));

    final third = noteGoesTo = editor('c');
    router.go(editNote);
    await tester.pumpAndSettle();
    expect(router.state.top, same(third));
    expect(editorState(tester), same(stateBefore));
  });

  testWidgets('go with identical routes changes nothing and notifies nobody', (
    tester,
  ) async {
    final first = editor('a');
    final router = await pumpEditor(tester, first);
    final stateBefore = router.state;
    final notifications = NotificationCounter(router);

    router.go(first);
    await tester.pumpAndSettle();

    expect(router.state, same(stateBefore));
    expect(notifications.count, 0);
  });
}
