// An observer that throws is reported; the others and the router's listeners
// still hear, and the navigation stays.

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/router_observer_fixtures.dart';

void main() {
  testWidgets('a throwing observer is reported, and the next observer and '
      'the listeners still hear', (tester) async {
    final next = RecordingObserver();
    final router = TypedRouter(
      routes: appRoutes,
      initialRoute: rooms,
      pageFactory: const TestPageFactory(),
      routerObservers: [_ThrowingObserver(), next],
    );
    addTearDown(router.dispose);
    await pumpWidgetsRouter(tester, router);
    final notifications = NotificationCounter(router);

    router.go(room7);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isStateError);
    expect(next.kinds, const [NavigationKind.go]);
    expect(notifications.count, 1);
    expect(router.state.routes, const [rooms, room7]);
  });
}

class _ThrowingObserver extends TypedRouterObserver {
  @override
  void didNavigate(NavigationChange change) =>
      throw StateError('analytics is down');
}
