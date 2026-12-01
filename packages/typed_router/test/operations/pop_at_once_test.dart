// router.pop of a page the navigator shows takes it off the navigator at
// once, as Navigator.pop and go_router's pop do.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/material_page_factory.dart';
import '../support/observer_fixtures.dart';
import '../support/operation_fixtures.dart';

Future<TypedRouter> pumpRoomsWith(
  WidgetTester tester, {
  NavigatorObserver? observer,
}) async {
  final router = TypedRouter(
    routes: appRoutes,
    initialRoute: rooms,
    pageFactory: const MaterialPageFactory(),
    observers: [?observer],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  return router;
}

void main() {
  testWidgets('after router.pop the navigator no longer has the page, '
      'without a pump', (tester) async {
    final observer = LogObserver();
    final router = await pumpRoomsWith(tester, observer: observer);
    router.push(room7);
    await tester.pumpAndSettle();
    observer.events.clear();

    router.pop();

    expect(isCurrent(tester, 'Rooms'), isTrue);
    expect(router.navigator?.canPop(), isFalse);
    expect(observer.events, ['pop unnamed']);
    expect(router.state.routes, const [rooms]);
  });

  testWidgets('a dialog shown right after router.pop stays on the page '
      'below', (tester) async {
    final router = await pumpRoomsWith(tester);
    router.push(room7);
    await tester.pumpAndSettle();
    final roomsContext = tester.element(
      find.text('Rooms', skipOffstage: false),
    );

    router.pop();
    final dialog = ResultProbe(
      showDialog<void>(
        context: roomsContext,
        builder: (context) => const Text('Leave?'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Leave?'), findsOneWidget);
    expect(dialog.isCompleted, isFalse);
    expect(router.state.routes, const [rooms]);
  });

  testWidgets('router.pop and Navigator.pop give the same state, frame and '
      'observer events', (tester) async {
    Future<(List<Object?>, bool, List<String>)> popWith(
      void Function(TypedRouter router) pop,
    ) async {
      final observer = LogObserver();
      final router = await pumpRoomsWith(tester, observer: observer);
      router.push(room7);
      await tester.pumpAndSettle();
      observer.events.clear();
      pop(router);
      final atOnce = (
        router.state.routes,
        isCurrent(tester, 'Rooms'),
        [...observer.events],
      );
      await tester.pumpAndSettle();
      expect(router.state.routes, const [rooms]);
      await tester.pumpWidget(const SizedBox());
      return atOnce;
    }

    final byRouter = await popWith((router) => router.pop());
    final byNavigator = await popWith(
      (router) => Navigator.of(tester.element(find.text('Room 7'))).pop(),
    );

    expect(byRouter.$1, byNavigator.$1);
    expect(byRouter.$2, byNavigator.$2);
    expect(byRouter.$3, byNavigator.$3);
  });

  testWidgets('pop right after push removes the page just pushed', (
    tester,
  ) async {
    final router = await pumpRoomsWith(tester);
    router.push(room7);
    await tester.pumpAndSettle();

    router
      ..push(editNote)
      ..pop();
    await tester.pumpAndSettle();

    expect(router.state.routes, const [rooms, room7]);
    expect(find.text('Room 7'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
