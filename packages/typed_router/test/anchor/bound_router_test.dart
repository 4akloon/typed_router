// The router TypedRouter.of returns: bound to its context, equal to the
// router, and the router's in everything but the anchors it carries.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/anchor_fixtures.dart';
import '../support/app_fixtures.dart';

class _FakeRouter extends Fake implements TypedRouter {}

/// Test pages; keeps every request it gets.
class _RecordingPageFactory implements PageFactory {
  final List<PageRequest> requests = [];

  @override
  Page<T> createPage<T>(PageRequest request) {
    requests.add(request);
    return const TestPageFactory().createPage<T>(request);
  }
}

void main() {
  testWidgets('a push on the router object gives no referrer', (tester) async {
    final router = await pumpAnchorApp(tester, const HomeRoute());

    unawaited(router.push(const OfferRoute('o')));
    await tester.pumpAndSettle();

    expect(find.text('o from nowhere'), findsOneWidget);
  });

  testWidgets('a kept router whose context is gone navigates without a '
      'referrer', (tester) async {
    await pumpAnchorApp(tester, const HomeRoute());
    await pushFrom(tester, 'home', const OfferRoute('a'));
    final kept = routerAt(tester, 'a button');
    kept.pop();
    await tester.pumpAndSettle();
    expect(find.text('a button', skipOffstage: false), findsNothing);

    unawaited(kept.push(const OfferRoute('c')));
    await tester.pumpAndSettle();

    expect(find.text('c from nowhere'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('of is equal to the router, not identical, and reads its state', (
    tester,
  ) async {
    final router = await pumpAnchorApp(tester, const HomeRoute());
    final bound = routerAt(tester, 'home button');
    final changes = <TypedRouterState>[];
    void listener() => changes.add(bound.state);
    bound.addListener(listener);

    unawaited(bound.push(const OfferRoute('o')));
    await tester.pumpAndSettle();
    bound.removeListener(listener);

    expect(bound, router);
    expect(router, bound);
    expect(bound.hashCode, router.hashCode);
    expect(bound, isNot(same(router)));
    expect(bound.state, same(router.state));
    expect(bound.canPop, isTrue);
    expect(changes, [router.state]);
  });

  testWidgets("an app's own router in a TypedRouterScope comes back as it is", (
    tester,
  ) async {
    final fake = _FakeRouter();
    final router = TypedRouter(
      routes: [
        RouteNode<HomeRoute>(
          build: (context, home) =>
              TypedRouterScope(router: fake, child: const Text('inner')),
        ),
      ],
      initialRoute: const HomeRoute(),
      pageFactory: const TestPageFactory(),
    );
    addTearDown(router.dispose);
    await pumpWidgetsRouter(tester, router);

    expect(routerAt(tester, 'inner'), same(fake));
  });

  testWidgets('the page factory gets the wrapped child with the same key and '
      'name', (tester) async {
    final pageFactory = _RecordingPageFactory();
    final router = TypedRouter(
      routes: [
        RouteNode<HomeRoute>(
          build: (context, home) => const ProbeScreen('home'),
        ),
        RouteNode<OfferRoute>(
          name: 'offer',
          build: (context, offer) => ProbeScreen(offer.name),
        ),
      ],
      initialRoute: const HomeRoute(),
      pageFactory: pageFactory,
    );
    addTearDown(router.dispose);
    await pumpWidgetsRouter(tester, router);

    unawaited(router.push(const OfferRoute('plain')));
    await tester.pumpAndSettle();
    final plain = pageFactory.requests.last;
    router.pop();
    await tester.pumpAndSettle();
    await pushFrom(tester, 'home', const OfferRoute('o'));

    final anchored = pageFactory.requests.last;
    final page = pageShowing(tester, 'o from home/button') as Page<Object?>?;
    expect(page?.key, anchored.key);
    expect(anchored.key.runtimeType, plain.key.runtimeType);
    expect([plain.name, anchored.name], ['offer', 'offer']);
    Finder referrersIn(PageRequest request) => find.descendant(
      of: find.byWidget(request.child),
      matching: find.byType(RouteReferrer<Place>),
    );
    expect(referrersIn(anchored), findsOneWidget);
    expect(
      find.descendant(
        of: referrersIn(anchored),
        matching: find.text('o from home/button'),
      ),
      findsOneWidget,
    );
  });
}
