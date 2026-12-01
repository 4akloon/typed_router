// didFail: a failed navigation, also reported through FlutterError; the state
// stays as it was.

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/exit_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/router_observer_fixtures.dart';

void main() {
  testWidgets('a throwing redirect is a RedirectFailure, also reported, the '
      'state unchanged', (tester) async {
    final observer = RecordingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      redirect: (context, target) =>
          target.top == room8 ? throw StateError('no session') : null,
    );
    final stateBefore = router.state;

    router.go(room8);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isStateError);
    expect(router.state, same(stateBefore));
    final failure = observer.failures.single;
    expect(failure, isA<RedirectFailure>());
    expect(failure.error, isStateError);
    expect(failure.kind, NavigationKind.go);
    expect(failure.target.top, room8);
  });

  testWidgets('a redirect loop is a RedirectFailure with a '
      'RedirectChainError', (tester) async {
    final observer = RecordingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      redirect: (context, target) => switch (target.top) {
        RoomRoute(:final id) when id == const RoomId(7) => room8,
        RoomRoute(:final id) when id == const RoomId(8) => room7,
        _ => null,
      },
    );

    router.push(room7).ignore();
    await tester.pumpAndSettle();

    tester.takeException();
    expect(observer.failures.single.error, isA<RedirectChainError>());
    expect(observer.failures.single.kind, NavigationKind.push);
  });

  testWidgets('a throwing onExit is an ExitFailure with the route', (
    tester,
  ) async {
    final log = ExitLog()..answer = (route) => throw StateError('broken');
    final observer = RecordingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      routes: exitRoutes(log),
      initialRoute: room7,
    );

    router.go(rooms);
    await tester.pumpAndSettle();

    tester.takeException();
    expect(
      observer.failures.single,
      isA<ExitFailure>()
          .having((failure) => failure.route, 'route', room7)
          .having((failure) => failure.kind, 'kind', NavigationKind.go),
    );
    expect(router.state.routes, const [rooms, room7]);
  });

  testWidgets('a throwing re-check is a recheck failure and the error screen '
      'shows', (tester) async {
    var isBroken = false;
    final observer = RecordingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      redirect: (context, target) =>
          isBroken ? throw StateError('broken') : null,
    );

    isBroken = true;
    router.refresh();
    await tester.pumpAndSettle();

    tester.takeException();
    expect(observer.failures.single.kind, NavigationKind.recheck);
    expect(router.state.error, isStateError);
    expect(find.textContaining('Bad state: broken'), findsOneWidget);
  });

  testWidgets('without observers only reportError, as before', (tester) async {
    final router = TypedRouter(
      routes: appRoutes,
      initialRoute: rooms,
      pageFactory: const TestPageFactory(),
      redirect: (context, target) =>
          target.top == room8 ? throw StateError('no session') : null,
    );
    addTearDown(router.dispose);
    await pumpWidgetsRouter(tester, router);

    router.go(room8);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isStateError);
    expect(router.state.routes, const [rooms]);
  });

  testWidgets('didFail may navigate', (tester) async {
    final observer = _GoingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      redirect: (context, target) =>
          target.top == room8 ? throw StateError('no session') : null,
    );
    observer.router = router;

    router.go(room8);
    await tester.pumpAndSettle();

    tester.takeException();
    expect(router.state.routes, const [editNote]);
    expect(find.text('Edit note'), findsOneWidget);
  });

  testWidgets('didFail may navigate after a failed re-check', (tester) async {
    var isBroken = false;
    final observer = _GoingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      redirect: (context, target) =>
          isBroken && target.top != editNote ? throw StateError('x') : null,
    );
    observer.router = router;

    isBroken = true;
    router.refresh();
    await tester.pumpAndSettle();

    tester.takeException();
    expect(router.state.routes, const [editNote]);
    expect(router.state.error, isNull);
  });

  testWidgets('didFail may navigate after a throwing onExit', (tester) async {
    final log = ExitLog()..answer = (route) => throw StateError('broken');
    final observer = _GoingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      routes: exitRoutes(log),
      initialRoute: room7,
    );
    observer.router = router;
    log.answer = (route) =>
        route == room7 && log.asked.length == 1 ? throw StateError('x') : true;

    router.go(rooms);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isStateError);
    expect(router.state.routes, const [editNote]);
  });
}

/// Goes to the note editor when a navigation fails.
class _GoingObserver extends RecordingObserver {
  TypedRouter? router;

  @override
  void didFail(NavigationFailure failure) => router?.go(editNote);
}
