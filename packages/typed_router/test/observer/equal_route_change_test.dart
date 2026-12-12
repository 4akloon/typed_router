// A change that only gives the entries equal routes anew is not a navigation
// for the router's observers; its listeners hear it, so the screen shows the
// new value.

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/router_observer_fixtures.dart';

/// Room 7, made anew on every call: equal, never identical.
RoomRoute _roomSeven() => RoomRoute(RoomId(int.parse('7')));

void main() {
  testWidgets('go to an equal route is not a navigation for router observers', (
    tester,
  ) async {
    final observer = RecordingObserver();
    final router = await pumpObservedApp(tester, observer);
    var listenerCalls = 0;
    router
      ..addListener(() => listenerCalls++)
      ..go(_roomSeven());
    await tester.pumpAndSettle();

    router.go(_roomSeven());
    await tester.pumpAndSettle();

    expect(observer.kinds, [NavigationKind.go]);
    expect(listenerCalls, 2);
  });

  testWidgets('pushReplacement with an equal route is heard', (tester) async {
    final observer = RecordingObserver();
    final router = await pumpObservedApp(tester, observer, initialRoute: room7);

    router.pushReplacement(_roomSeven()).ignore();
    await tester.pumpAndSettle();

    expect(observer.kinds, [NavigationKind.pushReplacement]);
  });
}
