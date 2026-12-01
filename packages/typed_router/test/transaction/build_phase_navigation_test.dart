// A navigation held while widgets build: dropped when the router is disposed
// before the frame ends. Tests the internal hold on a manual frame phase.

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/src/observer/router_observers.dart';
import 'package:typed_router/src/transaction/build_phase_navigation.dart';
import 'package:typed_router/src/transaction/navigation_controller.dart';
import 'package:typed_router/typed_router.dart' show NavigationKind;

import '../support/route_fixtures.dart';
import '../support/state_fixtures.dart';
import '../support/transaction_fixtures.dart';

const rooms = RoomsRoute();

void main() {
  late ManualFramePhase framePhase;
  late NavigationController controller;
  late BuildPhaseNavigation hold;

  setUp(() {
    framePhase = ManualFramePhase()..isBuilding = true;
    controller = NavigationController(
      initialState: stateOf([rooms]),
      framePhase: framePhase,
    );
    hold = BuildPhaseNavigation(
      framePhase,
      controller,
      const RouterObservers([]),
    );
  });

  test('a navigation held past dispose is dropped', () {
    var ran = false;
    hold.run(NavigationKind.go, () => ran = true);
    controller.dispose();

    framePhase.endFrame();

    expect(ran, isFalse);
  });

  test('an awaited navigation held past dispose completes with null', () async {
    final result = hold.runAwaited<String>(
      NavigationKind.push,
      () async => 'never',
    );
    controller.dispose();

    framePhase.endFrame();

    expect(await result, isNull);
  });
}
