// anchoredAt: a referrer given without a context, for the navigations of
// the view it returns only.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/anchor_fixtures.dart';
import '../support/app_fixtures.dart';

void main() {
  testWidgets('anchoredAt gives the pushed route its value as the referrer', (
    tester,
  ) async {
    final router = await pumpAnchorApp(tester, const HomeRoute());

    unawaited(
      router.anchoredAt(const Place('link')).push(const OfferRoute('o')),
    );
    await tester.pumpAndSettle();

    expect(find.text('o from link'), findsOneWidget);
  });

  testWidgets('anchoredAt chains types, the last of a type wins', (
    tester,
  ) async {
    final router = await pumpAnchorApp(tester, const HomeRoute());

    unawaited(
      router
          .anchoredAt(const Place('first'))
          .anchoredAt(const Mode('promo'))
          .anchoredAt(const Place('last'))
          .push(const OfferRoute('o')),
    );
    await tester.pumpAndSettle();

    expect(find.text('o from last'), findsOneWidget);
    expect(referrerAt<Mode>(tester, 'o button'), const Mode('promo'));
  });

  testWidgets('anchoredAt on a bound router wins over the anchor of its type '
      'and keeps the others', (tester) async {
    final router = TypedRouter(
      routes: [
        RouteNode<HomeRoute>(
          build: (context, home) => const RouteAnchor<Mode>(
            value: Mode('edit'),
            child: RouteAnchor<Place>(
              value: Place('home'),
              child: Text('button'),
            ),
          ),
        ),
        RouteNode<OfferRoute>(
          build: (context, offer) => ProbeScreen(offer.name),
        ),
      ],
      initialRoute: const HomeRoute(),
      pageFactory: const TestPageFactory(),
    );
    addTearDown(router.dispose);
    await pumpWidgetsRouter(tester, router);

    unawaited(
      routerAt(
        tester,
        'button',
      ).anchoredAt(const Place('given')).push(const OfferRoute('o')),
    );
    await tester.pumpAndSettle();

    expect(find.text('o from given'), findsOneWidget);
    expect(referrerAt<Mode>(tester, 'o button'), const Mode('edit'));
  });

  testWidgets('anchoredAt leaves the router itself without a referrer', (
    tester,
  ) async {
    final router = await pumpAnchorApp(tester, const HomeRoute());
    unawaited(
      router.anchoredAt(const Place('link')).push(const OfferRoute('o')),
    );
    await tester.pumpAndSettle();

    unawaited(router.push(const OfferRoute('c')));
    await tester.pumpAndSettle();

    expect(find.text('c from nowhere'), findsOneWidget);
  });
}
