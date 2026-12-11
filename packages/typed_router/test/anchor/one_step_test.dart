// A referrer is for one step: the next route gets the anchors of the
// place it is opened from, not the referrer of that place; and it is a
// snapshot of the moment of the call.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/anchor_fixtures.dart';
import '../support/app_fixtures.dart';
import '../support/material_page_factory.dart';

/// A screen without anchors: shows its referrer and a button.
class _BareScreen extends StatelessWidget {
  const _BareScreen(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('$name from ${RouteReferrer.maybeOf<Place>(context) ?? 'nowhere'}'),
      Text('$name button'),
    ],
  );
}

/// A screen that passes its referrer on: anchors itself with it.
class _RelayScreen extends StatelessWidget {
  const _RelayScreen(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => RouteAnchor<Place>(
    value: RouteReferrer.maybeOf<Place>(context) ?? Place(name),
    child: Text('$name button'),
  );
}

/// Home's anchor, which a test changes after a push.
final _homePlace = ValueNotifier(const Place('home'));

/// Home anchored at [_homePlace]; offers named `bare` and `relay` are
/// those screens, the rest probes.
Future<void> _pumpApp(
  WidgetTester tester, {
  PageFactory pageFactory = const TestPageFactory(),
}) async {
  _homePlace.value = const Place('home');
  final router = TypedRouter(
    routes: [
      RouteNode<HomeRoute>(
        build: (context, home) => ValueListenableBuilder(
          valueListenable: _homePlace,
          builder: (context, place, child) => RouteAnchor<Place>(
            value: place,
            child: const Text('home button'),
          ),
        ),
      ),
      RouteNode<OfferRoute>(
        build: (context, offer) => switch (offer.name) {
          'bare' => const _BareScreen('bare'),
          'relay' => const _RelayScreen('relay'),
          final name => ProbeScreen(name),
        },
      ),
    ],
    initialRoute: const HomeRoute(),
    pageFactory: pageFactory,
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
}

void main() {
  testWidgets('a referrer does not pass on to the next route', (tester) async {
    await _pumpApp(tester);
    await pushFrom(tester, 'home', const OfferRoute('b'));
    await pushFrom(tester, 'b', const OfferRoute('bare'));
    await pushFrom(tester, 'bare', const OfferRoute('d'));

    expect(find.text('bare from b/button', skipOffstage: false), findsOne);
    expect(find.text('d from nowhere'), findsOneWidget);
  });

  testWidgets('a route that anchors its referrer passes it on', (tester) async {
    await _pumpApp(tester);
    await pushFrom(tester, 'home', const OfferRoute('relay'));
    await pushFrom(tester, 'relay', const OfferRoute('d'));

    expect(find.text('d from home'), findsOneWidget);
  });

  testWidgets('the referrer keeps the value of the moment of the push', (
    tester,
  ) async {
    await _pumpApp(tester);
    await pushFrom(tester, 'home', const OfferRoute('b'));

    _homePlace.value = const Place('home', 'changed');
    await tester.pumpAndSettle();

    final homeButton = find.text('home button', skipOffstage: false);
    expect(
      RouteAnchor.maybeOf<Place>(tester.element(homeButton)),
      const Place('home', 'changed'),
    );
    expect(find.text('b from home'), findsOneWidget);
  });

  testWidgets('the referrer stays after pushReplacement removes the opener', (
    tester,
  ) async {
    await _pumpApp(tester);

    unawaited(
      routerAt(tester, 'home button').pushReplacement(const OfferRoute('b')),
    );
    await tester.pumpAndSettle();

    expect(find.text('home button', skipOffstage: false), findsNothing);
    expect(find.text('b from home'), findsOneWidget);
  });

  testWidgets("a push from a dialog gives the dialog's anchors, not its "
      'referrer', (tester) async {
    await _pumpApp(tester, pageFactory: const MaterialPageFactory());
    unawaited(
      showDialog<void>(
        context: tester.element(find.text('home button')),
        builder: (context) => Column(
          children: [
            Text('dialog from ${RouteReferrer.maybeOf<Place>(context)}'),
            const Text('bare dialog button'),
            const RouteAnchor<Place>(
              value: Place('dialog'),
              child: Text('dialog button'),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('dialog from home'), findsOneWidget);

    await pushFrom(tester, 'bare dialog', const OfferRoute('first'));
    final dialogButton = find.text('dialog button', skipOffstage: false);
    unawaited(
      TypedRouter.of(tester.element(dialogButton)).push(
        const OfferRoute('second'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('first from nowhere', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('second from dialog'), findsOneWidget);
  });
}
