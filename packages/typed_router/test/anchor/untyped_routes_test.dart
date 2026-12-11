// Routes the router does not build: Flutter's dialogs and sheets carry the
// anchors of their context as referrers; a page route pushed through the
// Navigator gets none, as Flutter gives it no context.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/anchor_fixtures.dart';
import '../support/material_page_factory.dart';

/// Shows what the route around it reads: the anchor and the referrer.
class _RouteContent extends StatelessWidget {
  const _RouteContent(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Text(
    '$name at ${RouteAnchor.maybeOf<Place>(context)} '
    'from ${RouteReferrer.maybeOf<Place>(context)}',
  );
}

Future<BuildContext> _homeButton(WidgetTester tester) async {
  final router = TypedRouter(
    routes: anchorRoutes(ShellHolder()),
    initialRoute: const HomeRoute(),
    pageFactory: const MaterialPageFactory(),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  return tester.element(find.text('home button'));
}

void main() {
  testWidgets('a Material dialog and sheet read the anchor of their context '
      'as the referrer', (tester) async {
    final button = await _homeButton(tester);

    unawaited(
      showDialog<void>(
        context: button,
        builder: (context) => const _RouteContent('dialog'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('dialog at null from home/button'), findsOneWidget);

    Navigator.of(tester.element(find.byType(_RouteContent))).pop();
    unawaited(
      showModalBottomSheet<void>(
        context: button,
        builder: (context) => const _RouteContent('sheet'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('sheet at null from home/button'), findsOneWidget);
  });

  testWidgets('a MaterialPageRoute pushed through Navigator gets no referrer', (
    tester,
  ) async {
    final button = await _homeButton(tester);

    unawaited(
      Navigator.of(button).push(
        MaterialPageRoute<void>(
          builder: (context) => const _RouteContent('page'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('page at null from null'), findsOneWidget);
  });
}
