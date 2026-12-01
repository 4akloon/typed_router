// A redirect that returns a new copy of a route whose fields lack value
// equality never lets it through; the error says why.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';

Future<Object?> errorOfGoingTo(
  WidgetTester tester,
  TypedRoute<Object?> route, {
  required TypedRoute<Object?>? Function(SearchRoute search) searchAnswer,
}) async {
  final router = TypedRouter(
    routes: [
      RouteNode<RoomsRoute>(build: (context, rooms) => const Text('Rooms')),
      RouteNode<SearchRoute>(
        build: (context, search) => const Text('Search'),
        redirect: (context, search, target) => searchAnswer(search),
      ),
      RouteNode<AccountRoute>(
        build: (context, account) => const Text('Account'),
        redirect: (context, account, target) =>
            SearchRoute(List.of(const ['a', 'b'])),
      ),
    ],
    initialRoute: rooms,
    pageFactory: const TestPageFactory(),
  );
  addTearDown(router.dispose);
  await pumpWidgetsRouter(tester, router);
  router.go(route);
  return tester.takeException();
}

void main() {
  testWidgets('a chain of copies of one route type hints at returning null', (
    tester,
  ) async {
    final error = await errorOfGoingTo(
      tester,
      SearchRoute(List.of(const ['a'])),
      searchAnswer: (search) => SearchRoute([...search.tags]),
    );

    expect(
      error,
      isA<RedirectChainError>().having(
        (error) => '$error',
        'message',
        allOf(contains('new copy of'), contains('return null')),
      ),
    );
  });

  testWidgets('a chain of different types has no hint', (tester) async {
    final error = await errorOfGoingTo(
      tester,
      const AccountRoute(),
      searchAnswer: (search) => const AccountRoute(),
    );

    expect(
      error,
      isA<RedirectChainError>().having(
        (error) => '$error',
        'message',
        isNot(contains('new copy of')),
      ),
    );
  });
}
