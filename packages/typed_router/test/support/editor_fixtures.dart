// An editor whose route carries a callback outside its fields: equal routes
// with different values, for the tests of what a kept entry shows.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import 'app_fixtures.dart';

/// An editor whose save callback lies outside its fields.
class EditorRoute extends TypedRoute<void> {
  const EditorRoute(this.id, this.onSave);

  final int id;
  final void Function() onSave;

  @override
  List<Object?> get fields => [id];
}

class EditorScreen extends StatefulWidget {
  const EditorScreen(this.route, {super.key});

  final EditorRoute route;

  @override
  State<EditorScreen> createState() => EditorScreenState();
}

class EditorScreenState extends State<EditorScreen> {
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: widget.route.onSave,
    child: Text('Editor ${widget.route.id}'),
  );
}

/// A router over an editor node and [appRoutes], shown and settled; the
/// editor's node asks [onExit] when given, and the router redirects with
/// [redirect].
Future<TypedRouter> pumpEditor(
  WidgetTester tester,
  TypedRoute<Object?> initialRoute, {
  bool Function(
    BuildContext context,
    EditorRoute editor,
    TypedRouterState target,
  )?
  onExit,
  TypedRoute<Object?>? Function(BuildContext context, TypedRouterState target)?
  redirect,
}) async {
  final router = TypedRouter(
    routes: [
      RouteNode<EditorRoute>(
        build: (context, editor) => EditorScreen(editor),
        onExit: onExit,
      ),
      ...appRoutes,
    ],
    initialRoute: initialRoute,
    pageFactory: const TestPageFactory(),
    redirect: redirect,
  );
  addTearDown(router.dispose);
  await pumpWidgetsRouter(tester, router);
  await tester.pumpAndSettle();
  return router;
}

/// The state of the editor's screen.
EditorScreenState editorState(WidgetTester tester) =>
    tester.state(find.byType(EditorScreen));
