// The recipe from the testing guide: one sample of every route, checked for a
// named node and value equality without navigating.

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';
import 'package:typed_router_example/scenarios/sign_in_routes.dart';
import 'package:typed_router_example/scenarios/sign_in_session.dart';
import 'package:typed_router_example/support/material_page_factory.dart';

/// One value per route class, built anew on every call.
List<TypedRoute<Object?>> sampleRoutes() => [
  // Not const: two calls must build different, equal values.
  // ignore: prefer_const_constructors
  HomeRoute(),
  // ignore: prefer_const_constructors
  AccountRoute(),
  // ignore: prefer_const_constructors
  AdminRoute(),
  // ignore: prefer_const_constructors
  NotAllowedRoute(),
  // ignore: prefer_const_constructors
  SignInRoute(returnTo: AccountRoute()),
];

void main() {
  test('every route has a named node and value equality', () {
    final session = SignInSession();
    addTearDown(session.dispose);
    final router = TypedRouter(
      routes: signInRoutes(session),
      initialRoute: const HomeRoute(),
      pageFactory: const MaterialPageFactory(),
    );
    addTearDown(router.dispose);
    final again = sampleRoutes();

    for (final (index, route) in sampleRoutes().indexed) {
      expect(router.nameOf(route), isNotNull, reason: '$route has no name');
      expect(route, again[index], reason: '$route has a field without ==');
    }
  });
}
