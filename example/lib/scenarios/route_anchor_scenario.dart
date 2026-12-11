import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';
import 'package:typed_router_example/catalogue/scenario.dart';
import 'package:typed_router_example/catalogue/scenario_frame.dart';
import 'package:typed_router_example/scenarios/route_anchor_routes.dart';
import 'package:typed_router_example/support/demo_button.dart';
import 'package:typed_router_example/support/demo_page.dart';
import 'package:typed_router_example/support/material_page_factory.dart';
import 'package:typed_router_example/support/router_demo.dart';

const routeAnchorScenario = Scenario(
  title: 'Where a route was opened from',
  summary: 'RouteAnchor marks a place; the opened route reads RouteReferrer.',
  instructions: [
    'Home has two sections, each under its own RouteAnchor. Open the offer '
        'from either: it shows where it is (its own anchor) and where it was '
        'opened from (its RouteReferrer).',
    'push and go carry the anchor, and so does a bottom sheet, as it carries '
        'the theme. anchoredAt gives a value where there is no context.',
    'From the offer, open another: it was opened from the offer, not from '
        'home. A referrer is for one step.',
  ],
  build: _build,
);

Widget _build(ScenarioFrame frame) => RouterDemo(
  frame: frame,
  createRouter: () => TypedRouter(
    routes: [
      RouteNode<HomeRoute>(build: (context, home) => const _HomePage()),
      // Anchored above the page: a context in the page sees the anchor.
      RouteNode<OfferRoute>(
        build: (context, offer) => RouteAnchor<Place>(
          value: Place('offer ${offer.number}'),
          child: _OfferPage(offer.number),
        ),
      ),
    ],
    initialRoute: const HomeRoute(),
    pageFactory: const MaterialPageFactory(),
  ),
);

class _HomePage extends StatelessWidget {
  const _HomePage();

  @override
  Widget build(BuildContext context) => const RouteAnchor<Place>(
    value: Place('home'),
    child: DemoPage(
      title: 'Home',
      actions: [
        RouteAnchor<Place>(value: Place('home', 'banner'), child: _Section()),
        RouteAnchor<Place>(value: Place('home', 'gallery'), child: _Section()),
      ],
    ),
  );
}

/// The ways to open an offer, from the place this section is anchored at.
class _Section extends StatelessWidget {
  const _Section();

  @override
  Widget build(BuildContext context) {
    final element = RouteAnchor.maybeOf<Place>(context)?.element;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Section: $element'),
        DemoButton(
          'push from $element',
          onPressed: () =>
              unawaited(TypedRouter.of(context).push(const OfferRoute(1))),
        ),
        DemoButton(
          'go from $element',
          onPressed: () => TypedRouter.of(context).go(const OfferRoute(1)),
        ),
        DemoButton(
          'sheet from $element',
          onPressed: () => unawaited(
            showModalBottomSheet<void>(
              context: context,
              builder: (context) => const _Origin('Sheet'),
            ),
          ),
        ),
        DemoButton(
          'push with anchoredAt',
          onPressed: () => unawaited(
            TypedRouter.of(
              context,
            ).anchoredAt(const Place('a link')).push(const OfferRoute(1)),
          ),
        ),
      ],
    );
  }
}

class _OfferPage extends StatelessWidget {
  const _OfferPage(this.number);

  final int number;

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Offer $number',
    actions: [
      _Origin('Offer $number'),
      DemoButton(
        'push offer ${number + 1}',
        onPressed: () =>
            unawaited(TypedRouter.of(context).push(OfferRoute(number + 1))),
      ),
    ],
  );
}

/// Where the route around it is, and where it was opened from.
class _Origin extends StatelessWidget {
  const _Origin(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Text(
      '$name is at ${RouteAnchor.maybeOf<Place>(context) ?? 'no anchor'}, '
      'opened from ${RouteReferrer.maybeOf<Place>(context) ?? 'nowhere'}',
    ),
  );
}
