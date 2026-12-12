// Which page of each operation gets the referrer: the new top one, where a
// redirect ends too; entries go keeps hold their own.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/anchor_fixtures.dart';
import '../support/app_fixtures.dart';

/// Counts the screens created, so a test sees a page updated in place.
class _CountedScreen extends StatefulWidget {
  const _CountedScreen(this.name, this.created);

  final String name;
  final List<String> created;

  @override
  State<_CountedScreen> createState() => _CountedScreenState();
}

class _CountedScreenState extends State<_CountedScreen> {
  @override
  void initState() {
    super.initState();
    widget.created.add(widget.name);
  }

  @override
  Widget build(BuildContext context) => ProbeScreen(widget.name);
}

Finder _offstageText(String text) => find.text(text, skipOffstage: false);

void main() {
  testWidgets('pushReplacement and pushAndRemoveUntil give the new top a '
      'referrer', (tester) async {
    await pumpAnchorApp(tester, const HomeRoute());
    await pushFrom(tester, 'home', const OfferRoute('a'));

    unawaited(
      routerAt(tester, 'a button').pushReplacement(const OfferRoute('b')),
    );
    await tester.pumpAndSettle();
    expect(find.text('b from a/button'), findsOneWidget);

    unawaited(
      routerAt(tester, 'b button').pushAndRemoveUntil(
        const OfferRoute('c'),
        (route) => route is HomeRoute,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('c from b/button'), findsOneWidget);
  });

  testWidgets('replace in place keeps the screen state and takes the new '
      'referrer', (tester) async {
    final created = <String>[];
    final router = TypedRouter(
      routes: [
        RouteNode<OfferRoute>(
          build: (context, offer) => _CountedScreen(offer.name, created),
        ),
      ],
      initialRoute: const OfferRoute('a'),
      pageFactory: const TestPageFactory(),
    );
    addTearDown(router.dispose);
    await pumpWidgetsRouter(tester, router);
    final pageKey =
        (pageShowing(tester, 'a from nowhere') as Page<Object?>?)?.key;

    unawaited(routerAt(tester, 'a button').replace(const OfferRoute('a')));
    await tester.pumpAndSettle();

    expect(find.text('a from a/button'), findsOneWidget);
    expect(created, ['a']);
    expect(
      (pageShowing(tester, 'a from a/button') as Page<Object?>?)?.key,
      pageKey,
    );
  });

  testWidgets('go gives the new top a referrer, not the ancestors it builds', (
    tester,
  ) async {
    await pumpAnchorApp(tester, const OfferRoute('x'));

    routerAt(tester, 'x button').go(const DetailRoute());
    await tester.pumpAndSettle();

    expect(find.text('detail from x/button'), findsOneWidget);
    expect(_offstageText('home from nowhere'), findsOneWidget);
  });

  testWidgets('entries go keeps hold their own referrers, an equal top route '
      'too', (tester) async {
    await pumpAnchorApp(tester, const OfferRoute('x'));
    routerAt(tester, 'x button').go(const HomeRoute());
    await tester.pumpAndSettle();
    await pushFrom(tester, 'home', const DetailRoute());

    routerAt(tester, 'detail button').go(const DetailRoute());
    await tester.pumpAndSettle();

    expect(find.text('detail from home/button'), findsOneWidget);
    expect(_offstageText('home from x/button'), findsOneWidget);
  });

  testWidgets('a redirected push gives the referrer to the page it ends on', (
    tester,
  ) async {
    await pumpAnchorApp(
      tester,
      const HomeRoute(),
      redirect: (context, target) => target.top == const OfferRoute('locked')
          ? const OfferRoute('sign in')
          : null,
    );

    await pushFrom(tester, 'home', const OfferRoute('locked'));

    expect(find.text('sign in from home/button'), findsOneWidget);
  });
}
