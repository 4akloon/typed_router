// A page that left the state reads the last state it was in while it
// animates out, as go_router keeps a route's GoRouterState; a page still on
// the stack reads the current state.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/material_page_factory.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';

/// Shows [label] and how many routes the state it reads holds.
class _StackCount extends StatelessWidget {
  const _StackCount(this.label);

  final String label;

  @override
  Widget build(BuildContext context) =>
      Text('$label sees ${TypedRouterState.of(context).routes.length}');
}

Future<TypedRouter> _pump(
  WidgetTester tester,
  TypedRoute<Object?> initial,
) async {
  final router = TypedRouter(
    routes: [
      RouteNode<RoomsRoute>(
        build: (context, rooms) => const _StackCount('Rooms'),
        children: [
          RouteNode<RoomRoute>(
            build: (context, room) => const _StackCount('Room'),
          ).withParent((room) => const RoomsRoute()),
        ],
      ),
    ],
    initialRoute: initial,
    pageFactory: const MaterialPageFactory(),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('a page that animates out reads the last state it was in', (
    tester,
  ) async {
    final router = await _pump(tester, room7);
    expect(find.text('Room sees 2'), findsOneWidget);

    router.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Room sees 2'), findsOneWidget);
    expect(find.text('Room sees 1'), findsNothing);
    expect(find.text('Rooms sees 1'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a page under another reads the current state', (tester) async {
    final router = await _pump(tester, rooms);

    router.push(room7).ignore();
    await tester.pumpAndSettle();

    expect(find.text('Rooms sees 2', skipOffstage: false), findsOneWidget);
  });
}
