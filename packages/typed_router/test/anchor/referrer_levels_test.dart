// Navigations back, between tabs and by the router itself give no
// referrer; pushes in tabs, while widgets build and waiting for onExit do.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';
import 'package:typed_router_test/typed_router_test.dart';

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

Finder _offstageText(String text) => find.text(text, skipOffstage: false);

void main() {
  testWidgets('pop, popUntil, back, goBranch, resetBranch and refresh give no '
      'referrer', (tester) async {
    var isLocked = false;
    final shells = ShellHolder();
    await pumpAnchorApp(
      tester,
      const FeedRoute(),
      shells: shells,
      redirect: (context, target) =>
          isLocked && target.top == const OfferRoute('c')
          ? const OfferRoute('sign in')
          : null,
    );
    await pushFrom(tester, 'feed', const FeedItemRoute('i'));
    await pushFrom(tester, 'i', const OfferRoute('a'));
    await pushFrom(tester, 'a', const OfferRoute('b'));

    routerAt(tester, 'b button').pop();
    await tester.pumpAndSettle();
    expect(find.text('a from i/button'), findsOneWidget);

    await pushFrom(tester, 'a', const OfferRoute('b'));
    await tester.systemBack();
    expect(find.text('a from i/button'), findsOneWidget);

    routerAt(tester, 'a button').popUntil((route) => route is FeedItemRoute);
    await tester.pumpAndSettle();
    expect(find.text('i from feed/button'), findsOneWidget);

    shells.shell?.goBranch<ProfileBranch>();
    await tester.pumpAndSettle();
    expect(find.text('profile from nowhere'), findsOneWidget);
    shells.shell?.goBranch<FeedBranch>();
    await tester.pumpAndSettle();
    expect(find.text('i from feed/button'), findsOneWidget);
    shells.shell?.resetBranch<FeedBranch>();
    await tester.pumpAndSettle();
    expect(find.text('feed from nowhere'), findsOneWidget);

    await pushFrom(tester, 'feed', const OfferRoute('c'));
    isLocked = true;
    routerAt(tester, 'c button').refresh();
    await tester.pumpAndSettle();
    expect(find.text('sign in from nowhere'), findsOneWidget);
  });

  testWidgets('pushes into a tab navigator and from a tab to the root get a '
      'referrer', (tester) async {
    final router = await pumpAnchorApp(tester, const FeedRoute());

    await pushFrom(tester, 'feed', const FeedItemRoute('i'));
    await pushFrom(tester, 'i', const OfferRoute('o'));

    expect(router.state.routes, const [
      FeedRoute(),
      FeedItemRoute('i'),
      OfferRoute('o'),
    ]);
    expect(_offstageText('i from feed/button'), findsOneWidget);
    expect(find.text('o from i/button'), findsOneWidget);
  });

  testWidgets('a push during build and one waiting for onExit carry the '
      'anchors of the call', (tester) async {
    final answer = Completer<bool>();
    final router = TypedRouter(
      routes: [
        RouteNode<HomeRoute>(
          build: (context, home) => const RouteAnchor<Place>(
            value: Place('home'),
            child: _PushingScreen(OfferRoute('a')),
          ),
        ),
        RouteNode<OfferRoute>(
          build: (context, offer) => ProbeScreen(offer.name),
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
    expect(find.text('a from home'), findsOneWidget);
    answer.complete(true);
    await tester.pumpAndSettle();

    expect(find.text('b from a/button'), findsOneWidget);
  });
}
