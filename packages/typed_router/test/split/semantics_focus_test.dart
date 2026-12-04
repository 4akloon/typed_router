// Semantics, focus and Esc in a split are native (spec 030, behaviours
// 37–39).

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/split_fixtures.dart';

/// The recipe: Esc pops the top detail through the navigator around the
/// split, as a back button in the frame would.
Widget _escapeFrame(
  BuildContext context,
  TypedRouterState state,
  List<SplitColumn> columns,
) => CallbackShortcuts(
  bindings: {
    const SingleActivator(LogicalKeyboardKey.escape): () =>
        Navigator.maybePop(context),
  },
  child: Row(
    children: [
      for (final column in columns) Expanded(child: column.child),
    ],
  ),
);

void main() {
  testWidgets('both panes are in the semantics tree when wide, the covered '
      'list is not when narrow', (tester) async {
    final semantics = tester.ensureSemantics();
    final log = ScreenLog();
    await pumpSplitApp(tester, user1, routes: [usersSplit(log)]);

    expect(find.bySemanticsLabel('Users body'), findsOneWidget);
    expect(find.bySemanticsLabel('User u1 body'), findsOneWidget);
    expect(find.bySemanticsLabel('Pick a user'), findsNothing);

    await resizeTo(tester, narrowWidth);

    expect(find.bySemanticsLabel('Users body'), findsNothing);
    expect(find.bySemanticsLabel('User u1 body'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a new detail takes focus and Tab leaves the detail pane for '
      'the frame', (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(tester, users, routes: [usersSplit(log)]);

    await settleAfter(tester, () => router.go(user1));
    expect(
      FocusScope.of(tester.element(find.text('User u1 body'))).hasFocus,
      isTrue,
    );

    await tester.tap(find.byKey(const ValueKey('User u1 field')));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    final focused = FocusManager.instance.primaryFocus?.context;
    expect(focused, isNotNull);
    expect(
      find.ancestor(
        of: find.byElementPredicate((element) => element == focused),
        matching: find.byType(UsersScreen),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Esc closes nothing, and the recipe pops the top detail', (
    tester,
  ) async {
    final log = ScreenLog();
    final plain = await pumpSplitApp(tester, user1, routes: [usersSplit(log)]);
    await tester.tap(find.byKey(const ValueKey('User u1 field')));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(plain.state.toString(), '[UsersRoute() > UserRoute(u1)]');

    final withRecipe = await pumpSplitApp(
      tester,
      user1,
      routes: [usersSplit(ScreenLog(), builder: _escapeFrame)],
    );
    await tester.tap(find.byKey(const ValueKey('User u1 field')));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(withRecipe.state.toString(), '[UsersRoute()]');
  });
}
