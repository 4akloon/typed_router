// The recipes in the README compile and work. The tests' own factories and
// route are the README's code, verbatim, so a recipe that drifts from them,
// or from the API, fails here or in the build.

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/anchor_fixtures.dart';
import '../support/captured_page_route.dart';
import '../support/material_page_factory.dart';

void main() {
  final recipes = RegExp(
    r'```dart\n(.*?)```',
    dotAll: true,
  ).allMatches(File('README.md').readAsStringSync()).map((match) => match[1]);

  for (final (factory, file) in [
    ('MaterialPageFactory', 'material_page_factory.dart'),
    ('CupertinoPageFactory', 'cupertino_page_factory.dart'),
  ]) {
    test('the README recipe for $factory is the code the tests run', () {
      final recipe = recipes.singleWhere(
        (code) => code?.contains('class $factory implements') ?? false,
      );

      expect(
        File('test/support/$file').readAsStringSync(),
        endsWith('$recipe'),
      );
    });
  }

  test('the README recipe of a route with captured themes is the code the '
      'tests run', () {
    final recipe = recipes.singleWhere(
      (code) => code?.contains('Route<T> capturedPageRoute<T>') ?? false,
    );

    expect(
      File('test/support/captured_page_route.dart').readAsStringSync(),
      endsWith('$recipe'),
    );
  });

  testWidgets('the README route with captured themes gets the referrer', (
    tester,
  ) async {
    final router = TypedRouter(
      routes: anchorRoutes(ShellHolder()),
      initialRoute: const HomeRoute(),
      pageFactory: const MaterialPageFactory(),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    final button = tester.element(find.text('home button'));

    unawaited(
      Navigator.of(button).push(
        capturedPageRoute<void>(button, (context) => const ProbeScreen('page')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('page from home/button'), findsOneWidget);
  });
}
