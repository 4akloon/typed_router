// A navigation held while widgets build, or waiting for onExit, carries
// the anchors of the moment it was called.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/anchor_fixtures.dart';
import '../support/app_fixtures.dart';

/// Pushes [route] from its own context the first time it builds.
class _PushingScreen extends StatefulWidget {
  const _PushingScreen(this.route);

  final TypedRoute<void> route;

  @override
  State<_PushingScreen> createState() => _PushingScreenState();
}

class _PushingScreenState extends State<_PushingScreen> {
  bool _hasPushed = false;

  @override
  Widget build(BuildContext context) {
    if (!_hasPushed) {
      _hasPushed = true;
      unawaited(TypedRouter.of(context).push(widget.route));
    }
    return const SizedBox.shrink();
  }
}

/// A page anchored at its name and [element], which a test changes.
class _OfferScreen extends StatelessWidget {
  const _OfferScreen(this.name, this.element);

  final String name;
  final ValueListenable<String> element;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: element,
    builder: (context, value, child) => RouteAnchor<Place>(
      value: Place(name, value),
      child: Column(
        children: [
          Text('$name from ${RouteReferrer.maybeOf<Place>(context)}'),
          Text('$name button'),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets('a push during build and one waiting for onExit carry the '
      'anchors of the call', (tester) async {
    final answer = Completer<bool>();
    final element = ValueNotifier('before');
    final router = TypedRouter(
      routes: [
        RouteNode<HomeRoute>(
          build: (context, home) => const RouteAnchor<Place>(
            value: Place('home'),
            child: _PushingScreen(OfferRoute('a')),
          ),
        ),
        RouteNode<OfferRoute>(
          build: (context, offer) => _OfferScreen(offer.name, element),
          onExit: (context, offer, target) => answer.future,
        ),
      ],
      initialRoute: const HomeRoute(),
      pageFactory: const TestPageFactory(),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      WidgetsApp.router(routerConfig: router, color: const Color(0xFF000000)),
    );
    tester.takeException();
    await tester.pumpAndSettle();
    expect(find.text('a from home'), findsOneWidget);

    unawaited(
      routerAt(tester, 'a button').pushReplacement(const OfferRoute('b')),
    );
    await tester.pumpAndSettle();
    // The place changes while onExit is asked: the push keeps the old one.
    element.value = 'after';
    await tester.pumpAndSettle();
    expect(find.text('a from home'), findsOneWidget);
    answer.complete(true);
    await tester.pumpAndSettle();

    expect(find.text('b from a/before'), findsOneWidget);
  });
}
