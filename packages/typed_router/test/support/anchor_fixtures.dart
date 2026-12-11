// An app for the RouteAnchor tests: every screen anchors its page and a
// button, and shows the referrer it was opened with; root pages, a page with
// a parent and tabs.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import 'anchor_routes.dart';
import 'app_fixtures.dart';

export 'anchor_routes.dart';

/// A place in the UI: a page and, inside it, an element.
class Place {
  const Place(this.page, [this.element]);

  final String page;
  final String? element;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is Place &&
      other.page == page &&
      other.element == element;

  @override
  int get hashCode => Object.hash(page, element);

  @override
  String toString() => element == null ? page : '$page/$element';
}

/// A second kind of mark, so tests see that types do not mix.
class Mode {
  const Mode(this.name);

  final String name;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType && other is Mode && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => name;
}

/// A screen anchored as its page, with a button anchored inside it; shows
/// `<name> from <referrer>`, and `<name> button` where navigations start.
class ProbeScreen extends StatelessWidget {
  const ProbeScreen(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) => RouteAnchor<Place>(
    value: Place(name),
    child: Column(
      children: [
        Text(
          '$name from ${RouteReferrer.maybeOf<Place>(context) ?? 'nowhere'}',
        ),
        RouteAnchor<Place>(
          value: Place(name, 'button'),
          child: Text('$name button'),
        ),
      ],
    ),
  );
}

/// The router of the screen showing [text].
TypedRouter routerAt(WidgetTester tester, String text) =>
    TypedRouter.of(tester.element(find.text(text)));

/// The referrer of type [T] of the route showing [text].
T? referrerAt<T extends Object>(WidgetTester tester, String text) =>
    RouteReferrer.maybeOf<T>(tester.element(find.text(text)));

/// Pushes [route] from the button of [page] and settles.
Future<void> pushFrom(
  WidgetTester tester,
  String page,
  TypedRoute<void> route,
) async {
  unawaited(routerAt(tester, '$page button').push(route));
  await tester.pumpAndSettle();
}

/// Shows a router over [anchorRoutes] at [initialRoute] in a WidgetsApp,
/// inside [above] when given; disposed when the test ends.
Future<TypedRouter> pumpAnchorApp(
  WidgetTester tester,
  TypedRoute<Object?> initialRoute, {
  ShellHolder? shells,
  TypedRoute<Object?>? Function(BuildContext context, TypedRouterState target)?
  redirect,
  FutureOr<bool> Function(
    BuildContext context,
    OfferRoute route,
    TypedRouterState target,
  )?
  onExit,
  Widget Function(Widget app)? above,
}) async {
  final router = TypedRouter(
    routes: anchorRoutes(shells ?? ShellHolder(), onExit: onExit),
    initialRoute: initialRoute,
    pageFactory: const TestPageFactory(),
    redirect: redirect,
  );
  addTearDown(router.dispose);
  final app = WidgetsApp.router(
    routerConfig: router,
    color: const Color(0xFF000000),
  );
  await tester.pumpWidget(above?.call(app) ?? app);
  return router;
}
