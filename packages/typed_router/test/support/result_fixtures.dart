// Notes and rooms for the result type tests, on Material pages.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import 'material_page_factory.dart';
import 'operation_fixtures.dart';
import 'route_fixtures.dart';

/// A note under the rooms, so a page opened by `go` has a page below.
class RoomNoteRoute extends TypedRoute<String> {
  const RoomNoteRoute();

  @override
  List<Object?> get fields => const [];
}

const roomNote = RoomNoteRoute();

Future<TypedRouter> pumpNotes(WidgetTester tester) async {
  final router = TypedRouter(
    routes: [
      const RouteNode<EditNoteRoute>(build: _screen),
      RouteNode<RoomsRoute>(
        build: _screen,
        children: [
          const RouteNode<RoomNoteRoute>(
            build: _screen,
          ).withParent((note) => const RoomsRoute()),
          const RouteNode<RoomRoute>(
            build: _screen,
          ).withParent((room) => const RoomsRoute()),
        ],
      ),
    ],
    initialRoute: rooms,
    pageFactory: const MaterialPageFactory(),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  return router;
}

Widget _screen(BuildContext context, TypedRoute<Object?> route) =>
    Text('$route');

ModalRoute<Object?>? routeShowing(
  WidgetTester tester,
  TypedRoute<Object?> route,
) => ModalRoute.of(tester.element(find.text('$route')));

/// Before Flutter 3.47 a `Route<T>` checks a popped result only in
/// `didPop`, whose `TypeError` leaves the navigator locked in debug: every
/// later navigator call, its `dispose` included, fails an assertion. The
/// page stays as on newer versions; the tests of what follows skip there.
final bool navigatorLockedAfterResultTypeError = _isBefore347(
  FlutterVersion.version,
);

bool _isBefore347(String? version) => switch (version?.split('.')) {
  [final major, final minor, ...] =>
    int.tryParse(major) == 3 && (int.tryParse(minor) ?? 0) < 47,
  _ => false,
};
