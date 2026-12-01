// Every page closed past the router is back: the back button, the gestures,
// Navigator.pop and the app bar's BackButton; router.pop is pop.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';
import 'package:typed_router_test/typed_router_test.dart';

import '../support/exit_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/router_observer_fixtures.dart';

Future<(TypedRouter, RecordingObserver)> pumpRoomOver(
  WidgetTester tester,
) async {
  final observer = RecordingObserver();
  final router = await pumpObservedApp(tester, observer);
  router.push(room7).ignore();
  await tester.pumpAndSettle();
  observer.changes.clear();
  return (router, observer);
}

void main() {
  testWidgets('system back and predictive back are back', (tester) async {
    final (router, observer) = await pumpRoomOver(tester);
    await tester.systemBack();
    router.push(room7).ignore();
    await tester.pumpAndSettle();
    await tester.predictiveBack();

    expect(observer.kinds, const [
      NavigationKind.back,
      NavigationKind.push,
      NavigationKind.back,
    ]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('the iOS swipe is back', (tester) async {
    final (_, observer) = await pumpRoomOver(tester);

    await tester.iosEdgeSwipe();
    await tester.pumpAndSettle();

    expect(observer.kinds, const [NavigationKind.back]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('Navigator.pop and Navigator.maybePop (a BackButton) of a router '
      'page are back, router.pop of it is pop', (tester) async {
    final (router, observer) = await pumpRoomOver(tester);

    Navigator.of(tester.element(find.text('Room 7'))).pop();
    await tester.pumpAndSettle();
    router.push(room7).ignore();
    await tester.pumpAndSettle();
    // What a BackButton does.
    await Navigator.maybePop(tester.element(find.text('Room 7')));
    await tester.pumpAndSettle();
    router.push(room7).ignore();
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();

    expect(observer.kinds, const [
      NavigationKind.back,
      NavigationKind.push,
      NavigationKind.back,
      NavigationKind.push,
      NavigationKind.pop,
    ]);
  });

  testWidgets('back on a page with onExit is back', (tester) async {
    final observer = RecordingObserver();
    await pumpObservedApp(
      tester,
      observer,
      routes: exitRoutes(ExitLog()),
      initialRoute: room7,
    );
    observer.changes.clear();

    await tester.systemBack();
    await tester.pumpAndSettle();

    expect(observer.kinds, const [NavigationKind.back]);
  });
}
