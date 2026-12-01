// TypedRouter(navigatorKey:) gives the root navigator a key of the app's own,
// as GoRouter(navigatorKey:), for code that reads its context from outside the
// widget tree.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/material_page_factory.dart';
import '../support/operation_fixtures.dart';

Future<TypedRouter> pumpRoomsWithKey(
  WidgetTester tester, {
  GlobalKey<NavigatorState>? navigatorKey,
}) async {
  final router = TypedRouter(
    routes: appRoutes,
    initialRoute: rooms,
    pageFactory: const MaterialPageFactory(),
    navigatorKey: navigatorKey,
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  return router;
}

void main() {
  testWidgets('the root navigator takes the given key, and its context shows '
      'a dialog', (tester) async {
    final rootKey = GlobalKey<NavigatorState>();
    final router = await pumpRoomsWithKey(tester, navigatorKey: rootKey);

    expect(router.navigator, same(rootKey.currentState));
    if (rootKey.currentContext case final context?) {
      showDialog<void>(
        context: context,
        builder: (context) => const Text('From a service'),
      ).ignore();
    }
    await tester.pumpAndSettle();

    expect(find.text('From a service'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('From a service'), findsNothing);
    expect(find.text('Rooms'), findsOneWidget);
  });

  testWidgets('navigatorOf the root slot is the given key\'s navigator', (
    tester,
  ) async {
    final rootKey = GlobalKey<NavigatorState>();
    final router = await pumpRoomsWithKey(tester, navigatorKey: rootKey);

    expect(router.navigatorOf(NavigatorSlot.root), same(rootKey.currentState));
  });

  testWidgets('without a key the router makes its own', (tester) async {
    final router = await pumpRoomsWithKey(tester);

    expect(
      router.navigator,
      same(Navigator.of(tester.element(find.text('Rooms')))),
    );
    expect(router.navigatorOf(NavigatorSlot.root), same(router.navigator));
  });
}
