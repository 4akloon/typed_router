// didNavigate for tabs, re-checks, navigation held while building and pops
// that waited for onExit.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/build_phase_fixtures.dart';
import '../support/exit_fixtures.dart';
import '../support/nested_tabs_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/router_observer_fixtures.dart';
import '../support/tabs_fixtures.dart';

void main() {
  testWidgets('goBranch is branchSwitch, resetBranch is branchReset, '
      'goBranch of nested tabs one change', (tester) async {
    final observer = RecordingObserver();
    await pumpObservedApp(
      tester,
      observer,
      routes: nestedTabsRoutes(ScreenLog()),
    );
    final inner = shellWith(tester, FriendsBranch);
    observer.changes.clear();
    await settled(tester, inner.goBranch<FriendsBranch>);
    await settled(tester, inner.resetBranch<RoomsBranch>);
    expect(observer.kinds, const [
      NavigationKind.branchSwitch,
      NavigationKind.branchReset,
    ]);
    await settled(tester, () => shellWith(tester, OuterAccount).goBranchAt(1));
    observer.changes.clear();

    await settled(tester, inner.goBranch<FriendsBranch>);

    expect(observer.kinds, const [NavigationKind.branchSwitch]);
    expect(observer.changes.single.next.routes, const [friends]);
  });

  testWidgets('refresh, refreshListenable and showing the router with a '
      'redirect are recheck', (tester) async {
    final signedOut = ValueNotifier(false);
    addTearDown(signedOut.dispose);
    var isKickedOut = false;
    final observer = RecordingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      initialRoute: room8,
      refreshListenable: signedOut,
      redirect: (context, target) => switch (target.top) {
        RoomRoute() when signedOut.value || isKickedOut => rooms,
        final RoomRoute room when room == room8 => room7,
        _ => null,
      },
    );
    expect(observer.kinds, const [NavigationKind.recheck]);

    signedOut.value = true;
    await tester.pumpAndSettle();
    signedOut.value = false;
    router.push(room7).ignore();
    await tester.pumpAndSettle();
    isKickedOut = true;
    router.refresh();
    await tester.pumpAndSettle();

    expect(observer.kinds, const [
      NavigationKind.recheck,
      NavigationKind.recheck,
      NavigationKind.push,
      NavigationKind.recheck,
    ]);
    expect(router.state.routes, const [rooms]);
  });

  testWidgets('a navigation while building is reported after the frame', (
    tester,
  ) async {
    final observer = RecordingObserver();
    final router = TypedRouter(
      routes: [
        RouteNode<RoomsRoute>(
          build: (context, rooms) =>
              NavigatingScreen((router) => router.go(const AccountRoute())),
        ),
        RouteNode<AccountRoute>(
          build: (context, account) => const Text('Account'),
        ),
      ],
      initialRoute: rooms,
      pageFactory: const TestPageFactory(),
      routerObservers: [observer],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      WidgetsApp.router(routerConfig: router, color: const Color(0xFF000000)),
    );
    tester.takeException();

    expect(observer.kinds, const [NavigationKind.go]);
    expect(router.state.routes, const [AccountRoute()]);
    expect(
      observer.warnings.whereType<NavigationDuringBuildWarning>(),
      hasLength(1),
    );
  });

  testWidgets('a Future onExit: true reports the operation\'s kind, false '
      'reports nothing', (tester) async {
    final log = ExitLog();
    final observer = RecordingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      routes: exitRoutes(log),
      initialRoute: room7,
    );
    observer.changes.clear();

    final refusal = log.answerLater();
    router.pop();
    refusal.complete(false);
    await tester.pumpAndSettle();
    expect(observer.changes, isEmpty);

    final consent = log.answerLater();
    router.pop();
    consent.complete(true);
    await tester.pumpAndSettle();
    expect(observer.kinds, const [NavigationKind.pop]);
  });
}
