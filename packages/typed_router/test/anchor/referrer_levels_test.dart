// Navigations back, between tabs and by the router itself give no
// referrer; pushes in tabs do; a page kept after a native pop keeps its own.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router_test/typed_router_test.dart';

import '../support/anchor_fixtures.dart';
import '../support/only_page_pop_error.dart';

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

  testWidgets('the only page, popped natively and kept, keeps its referrer', (
    tester,
  ) async {
    await pumpAnchorApp(tester, const HomeRoute());
    unawaited(
      routerAt(tester, 'home button').pushReplacement(const OfferRoute('b')),
    );
    await tester.pumpAndSettle();

    Navigator.of(tester.element(find.text('b button'))).pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), onlyPagePopError);

    expect(find.text('b from home/button'), findsOneWidget);
  });
}
