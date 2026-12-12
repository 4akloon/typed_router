// An onExit that navigates before an await fails the navigation as a hook
// that throws does: reported, heard by the observers, the state unchanged.

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/exit_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/router_observer_fixtures.dart';

void main() {
  testWidgets(
    'an onExit that navigates is an ExitFailure with a FlutterError',
    (tester) async {
      final log = ExitLog();
      final observer = RecordingObserver();
      late final TypedRouter router;
      log.answer = (route) {
        router.go(room8);
        return true;
      };
      router = await pumpObservedApp(
        tester,
        observer,
        routes: exitRoutes(log),
        initialRoute: room7,
      );

      router.go(account);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isA<FlutterError>());
      expect(
        observer.failures.single,
        isA<ExitFailure>()
            .having((failure) => failure.route, 'route', room7)
            .having((failure) => failure.error, 'error', isA<FlutterError>()),
      );
      expect(log.asked, const [room7]);
      expect(router.state.routes, const [rooms, room7]);
    },
  );
}
