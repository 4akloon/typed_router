// A navigation held while widgets build: a refreshListenable that notifies
// then, and a held push that fails.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/build_phase_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';

void main() {
  testWidgets('a refreshListenable that notifies while building re-checks '
      'after the frame', (tester) async {
    final signedOut = ValueNotifier(false);
    addTearDown(signedOut.dispose);
    final router = await pumpNavigatingRooms(
      tester,
      (router) => signedOut.value = true,
      refreshListenable: signedOut,
      redirect: (context, target) => signedOut.value && target.top is RoomsRoute
          ? const AccountRoute()
          : null,
    );

    expect(
      tester.takeException(),
      isA<FlutterError>().having(
        (error) => error.message,
        'message',
        contains('Navigation was requested while widgets build'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.state.routes, const [AccountRoute()]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a push held while building that fails completes its future '
      'with the error', (tester) async {
    Object? error;
    await pumpNavigatingRooms(
      tester,
      (router) => router
          .push(routeWithoutNode)
          .then<void>((_) {}, onError: (Object failure) => error = failure),
    );
    tester.takeException();
    await tester.pumpAndSettle();

    expect(error, isArgumentError);
    expect(tester.takeException(), isNull);
  });
}
