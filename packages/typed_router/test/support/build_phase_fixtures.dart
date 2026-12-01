// A screen that navigates from its initState, for the tests of navigation
// asked for while widgets build.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import 'app_fixtures.dart';
import 'operation_fixtures.dart';
import 'route_fixtures.dart';

/// A screen that navigates with [navigate] from its initState.
class NavigatingScreen extends StatefulWidget {
  const NavigatingScreen(this.navigate, {super.key});

  final void Function(TypedRouter router) navigate;

  @override
  State<NavigatingScreen> createState() => _NavigatingScreenState();
}

class _NavigatingScreenState extends State<NavigatingScreen> {
  @override
  void initState() {
    super.initState();
    widget.navigate(TypedRouter.of(context));
  }

  @override
  Widget build(BuildContext context) => const Text('Rooms');
}

/// Rooms whose screen navigates with [navigate] from its initState, a note
/// editor and an account; shown in a WidgetsApp.
Future<TypedRouter> pumpNavigatingRooms(
  WidgetTester tester,
  void Function(TypedRouter router) navigate, {
  TypedRoute<Object?>? Function(BuildContext context, TypedRouterState target)?
  redirect,
  Listenable? refreshListenable,
}) async {
  final router = TypedRouter(
    routes: [
      RouteNode<RoomsRoute>(
        build: (context, rooms) => NavigatingScreen(navigate),
      ),
      const RouteNode<EditNoteRoute>(build: _note),
      RouteNode<AccountRoute>(
        build: (context, account) => const Text('Account'),
      ),
    ],
    initialRoute: rooms,
    pageFactory: const TestPageFactory(),
    redirect: redirect,
    refreshListenable: refreshListenable,
  );
  addTearDown(router.dispose);
  await pumpWidgetsRouter(tester, router);
  return router;
}

Widget _note(BuildContext context, EditNoteRoute note) =>
    const Text('Edit note');
