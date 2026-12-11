// What the route opened from below an anchor reads: the anchors of the call,
// as referrers, and nothing else of the place it was opened from.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/anchor_fixtures.dart';
import '../support/app_fixtures.dart';

/// An inherited widget of the app's own, not an anchor.
class _Marker extends InheritedWidget {
  const _Marker({required super.child});

  @override
  bool updateShouldNotify(_Marker oldWidget) => false;
}

/// Shows home with `button` inside [around], and offers as probes.
Future<void> _pumpHome(
  WidgetTester tester,
  Widget Function(Widget button) around,
) async {
  final router = TypedRouter(
    routes: [
      RouteNode<HomeRoute>(
        build: (context, home) => around(const Text('button')),
      ),
      RouteNode<OfferRoute>(build: (context, offer) => ProbeScreen(offer.name)),
    ],
    initialRoute: const HomeRoute(),
    pageFactory: const TestPageFactory(),
  );
  addTearDown(router.dispose);
  await pumpWidgetsRouter(tester, router);
  unawaited(routerAt(tester, 'button').push(const OfferRoute('offer')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a route pushed from below an anchor reads it as its referrer', (
    tester,
  ) async {
    await pumpAnchorApp(tester, const HomeRoute());

    await pushFrom(tester, 'home', const OfferRoute('offer'));

    expect(find.text('offer from home/button'), findsOneWidget);
    expect(
      referrerAt<Place>(tester, 'offer button'),
      const Place('home', 'button'),
    );
  });

  testWidgets("the opened route's own anchor is where it is, not where it "
      'came from', (tester) async {
    await pumpAnchorApp(tester, const HomeRoute());

    await pushFrom(tester, 'home', const OfferRoute('offer'));

    expect(
      RouteAnchor.maybeOf<Place>(
        tester.element(find.text('offer from home/button')),
      ),
      const Place('offer'),
    );
  });

  testWidgets('other inherited widgets and the theme above the button do not '
      'become referrers', (tester) async {
    await _pumpHome(
      tester,
      (button) => DefaultTextStyle(
        style: const TextStyle(fontSize: 31),
        child: _Marker(
          child: RouteAnchor<Place>(value: const Place('home'), child: button),
        ),
      ),
    );

    final offer = tester.element(find.text('offer from home'));
    expect(DefaultTextStyle.of(offer).style.fontSize, isNot(31));
    expect(offer.getInheritedWidgetOfExactType<_Marker>(), isNull);
  });

  testWidgets('anchors of different types all become referrers, of one type '
      'the nearest', (tester) async {
    await _pumpHome(
      tester,
      (button) => RouteAnchor<Mode>(
        value: const Mode('edit'),
        child: RouteAnchor<Place>(
          value: const Place('home'),
          child: RouteAnchor<Place>(
            value: const Place('home', 'list'),
            child: button,
          ),
        ),
      ),
    );

    expect(find.text('offer from home/list'), findsOneWidget);
    expect(referrerAt<Mode>(tester, 'offer button'), const Mode('edit'));
  });

  testWidgets('an anchor above the root navigator is seen everywhere and '
      'never a referrer', (tester) async {
    await pumpAnchorApp(
      tester,
      const HomeRoute(),
      above: (app) => RouteAnchor<Mode>(value: const Mode('app'), child: app),
    );

    await pushFrom(tester, 'home', const OfferRoute('offer'));

    final offer = tester.element(find.text('offer button'));
    expect(RouteAnchor.maybeOf<Mode>(offer), const Mode('app'));
    expect(RouteReferrer.maybeOf<Mode>(offer), isNull);
    expect(find.text('offer from home/button'), findsOneWidget);
  });
}
