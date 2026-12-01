// A navigation asked for while widgets build applies after the frame, in debug
// and release alike; debug reports it.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/build_phase_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';

void main() {
  testWidgets('go from initState is reported in debug and applied after the '
      'frame', (tester) async {
    List<Object?>? routesRightAfter;
    final router = await pumpNavigatingRooms(tester, (router) {
      router.go(const AccountRoute());
      routesRightAfter = router.state.routes;
    });
    expect(routesRightAfter, const [rooms]);

    expect(
      tester.takeException(),
      isA<FlutterError>().having(
        (error) => error.message,
        'message',
        contains('while widgets build'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.state.routes, const [AccountRoute()]);
    expect(find.text('Account'), findsOneWidget);
  });

  testWidgets('a push while building completes with the result of its page', (
    tester,
  ) async {
    late ResultProbe<String> note;
    final router = await pumpNavigatingRooms(
      tester,
      (router) => note = ResultProbe(router.push(editNote)),
    );
    tester.takeException();
    await tester.pumpAndSettle();
    expect(router.state.routes, const [rooms, editNote]);
    expect(find.text('Edit note'), findsOneWidget);

    router.pop('Buy milk');
    await tester.pumpAndSettle();

    expect(note.completions, ['Buy milk']);
  });

  testWidgets('navigating from inside a redirect still fails in debug', (
    tester,
  ) async {
    TypedRouter? shown;
    final router = await pumpNavigatingRooms(
      tester,
      (router) {},
      redirect: (context, target) {
        shown?.go(const AccountRoute());
        return null;
      },
    );
    shown = router;

    router.refresh();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isAssertionError);
    expect(router.state.routes, const [rooms]);
  });
}
