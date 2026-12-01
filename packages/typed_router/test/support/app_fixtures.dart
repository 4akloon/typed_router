// A small app for integration tests: screens, a route tree and page factories
// built on widgets.dart only.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import 'route_fixtures.dart';

/// A route whose node has its own page factory, like a create-room sheet.
class CreateRoomRoute extends TypedRoute<void> {
  const CreateRoomRoute();

  @override
  List<Object?> get fields => const [];
}

/// The rooms list; stateful, so tests can see whether its state survives.
class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => RoomsScreenState();
}

class RoomsScreenState extends State<RoomsScreen> {
  @override
  Widget build(BuildContext context) => const Text('Rooms');
}

/// Rooms with a room and a create-room sheet under them, and a note
/// editor that returns the edited text.
final List<TreeNode<NoParentRoute>> appRoutes = [
  const RouteNode<EditNoteRoute>(build: _editNoteScreen),
  RouteNode<RoomsRoute>(
    build: (context, route) => const RoomsScreen(),
    children: [
      RouteNode<RoomRoute>(
        build: (context, room) => Text('Room ${room.id.value}'),
      ).withParent((room) => const RoomsRoute()),
      const RouteNode<CreateRoomRoute>(
        build: _createRoomScreen,
        pageFactory: SheetPageFactory(),
      ).withParent((createRoom) => const RoomsRoute()),
    ],
  ),
];

Widget _createRoomScreen(BuildContext context, CreateRoomRoute route) =>
    const Text('Create room');

Widget _editNoteScreen(BuildContext context, EditNoteRoute route) =>
    const Text('Edit note');

/// A page that needs nothing but widgets.dart.
class TestPage<T> extends Page<T> {
  const TestPage({required this.child, super.key, super.name});

  final Widget child;

  /// A page-based route: it shows the child of the page it currently has,
  /// as MaterialPage does, so a page updated in place shows its new child.
  @override
  Route<T> createRoute(BuildContext context) => PageRouteBuilder<T>(
    settings: this,
    pageBuilder: (context, animation, secondaryAnimation) =>
        switch (ModalRoute.of(context)?.settings) {
          final TestPage<Object?> page => page.child,
          _ => child,
        },
  );
}

/// The kind of page [SheetPageFactory] creates.
class SheetPage<T> extends TestPage<T> {
  const SheetPage({required super.child, super.key, super.name});
}

/// The router's factory in tests: [TestPage]s.
class TestPageFactory implements PageFactory {
  const TestPageFactory();

  @override
  Page<T> createPage<T>(PageRequest request) =>
      TestPage<T>(key: request.key, name: request.name, child: request.child);
}

/// A node's own factory: [SheetPage]s.
class SheetPageFactory implements PageFactory {
  const SheetPageFactory();

  @override
  Page<T> createPage<T>(PageRequest request) =>
      SheetPage<T>(key: request.key, name: request.name, child: request.child);
}

/// A factory that forgets to pass the request key.
class KeylessPageFactory implements PageFactory {
  const KeylessPageFactory();

  @override
  Page<T> createPage<T>(PageRequest request) =>
      TestPage<T>(child: request.child);
}

/// A router over [appRoutes], disposed when the test ends.
TypedRouter appRouter(
  TypedRoute<Object?> initialRoute, {
  PageFactory pageFactory = const TestPageFactory(),
}) {
  final router = TypedRouter(
    routes: appRoutes,
    initialRoute: initialRoute,
    pageFactory: pageFactory,
  );
  addTearDown(router.dispose);
  return router;
}

/// Shows [router] in a [WidgetsApp.router]: no Material, no Cupertino.
Future<void> pumpWidgetsRouter(WidgetTester tester, TypedRouter router) =>
    tester.pumpWidget(
      WidgetsApp.router(routerConfig: router, color: const Color(0xFF000000)),
    );

/// The page whose screen shows [text], as the navigator holds it.
Object? pageShowing(WidgetTester tester, String text) => ModalRoute.of(
  tester.element(find.text(text, skipOffstage: false)),
)?.settings;

/// Whether the route of the page showing [text] is its navigator's top one.
bool isCurrent(WidgetTester tester, String text) =>
    ModalRoute.of(
      tester.element(find.text(text, skipOffstage: false)),
    )?.isCurrent ??
    false;
