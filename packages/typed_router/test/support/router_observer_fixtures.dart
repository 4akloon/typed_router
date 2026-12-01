// A TypedRouterObserver that records what it hears, and an app to observe.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import 'app_fixtures.dart';
import 'back_fixtures.dart';
import 'material_page_factory.dart';
import 'operation_fixtures.dart';

/// Records every change, failure and warning it hears.
class RecordingObserver extends TypedRouterObserver {
  final List<NavigationChange> changes = [];
  final List<NavigationFailure> failures = [];
  final List<RouterWarning> warnings = [];

  /// The kinds of the changes heard, in order.
  List<NavigationKind> get kinds => [
    for (final change in changes) change.kind,
  ];

  @override
  void didNavigate(NavigationChange change) => changes.add(change);

  @override
  void didFail(NavigationFailure failure) => failures.add(failure);

  @override
  void didWarn(RouterWarning warning) => warnings.add(warning);
}

/// A router over [routes] (the app's rooms by default) heard by [observer],
/// on Material pages with the predictive back theme; disposed when the test
/// ends.
Future<TypedRouter> pumpObservedApp(
  WidgetTester tester,
  RecordingObserver observer, {
  List<TreeNode<NoParentRoute>>? routes,
  TypedRoute<Object?> initialRoute = rooms,
  TypedRoute<Object?>? Function(BuildContext context, TypedRouterState target)?
  redirect,
  Listenable? refreshListenable,
}) async {
  final router = TypedRouter(
    routes: routes ?? appRoutes,
    initialRoute: initialRoute,
    pageFactory: const MaterialPageFactory(),
    redirect: redirect,
    refreshListenable: refreshListenable,
    routerObservers: [observer],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(routerConfig: router, theme: predictiveBackTheme),
  );
  await tester.pumpAndSettle();
  return router;
}
