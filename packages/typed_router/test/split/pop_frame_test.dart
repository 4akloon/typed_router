// The first column is a navigator's first page: maybePop does nothing,
// pop takes the split; the placeholder is part of the frame (spec 030,
// behaviours 27–28).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/operation_fixtures.dart' show ResultProbe;
import '../support/split_fixtures.dart';

class _PickRoute extends TypedRoute<String> {
  const _PickRoute();

  @override
  List<Object?> get fields => const [];
}

class _NoteRoute extends TypedRoute<String> {
  const _NoteRoute();

  @override
  List<Object?> get fields => const [];
}

List<TreeNode<NoParentRoute>> _routes(ScreenLog log) => [
  accountNode(log),
  usersSplit(log),
];

NavigatorState _navigatorOf(WidgetTester tester, String text) =>
    Navigator.of(tester.element(find.text(text)));

void main() {
  testWidgets('Navigator.maybePop from the first column does nothing, as on '
      "a navigator's first page", (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(tester, user1, routes: _routes(log));

    final popped = await _navigatorOf(tester, 'Users body').maybePop();
    await tester.pumpAndSettle();

    expect(popped, isFalse);
    expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
  });

  testWidgets('Navigator.pop from the first column closes the split', (
    tester,
  ) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(tester, account, routes: _routes(log));
    final split = ResultProbe(router.push(users));
    final user = ResultProbe(router.push(user1));
    await tester.pumpAndSettle();
    expect(
      router.state.toString(),
      'AccountRoute() > [UsersRoute() > UserRoute(u1)]',
    );

    _navigatorOf(tester, 'Users body').pop();
    await tester.pumpAndSettle();

    expect(router.state.toString(), 'AccountRoute()');
    expect(split.completions, [null]);
    expect(user.completions, [null]);
  });

  testWidgets('Navigator.pop with a result from a left column closes the '
      'split with it for the route that opened the split', (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      account,
      routes: [
        accountNode(log),
        SplitShellNode<NoParentRoute>(
          maximumColumns: columnsFor,
          children: [
            RouteNode<_PickRoute>(
              build: (context, route) => const Text('Pick body'),
              children: [
                RouteNode<_NoteRoute>(
                  build: (context, route) => const Text('Note body'),
                ).withParent((note) => const _PickRoute()),
              ],
            ),
          ],
        ),
      ],
    );
    final pick = ResultProbe(router.push(const _PickRoute()));
    final note = ResultProbe(router.push(const _NoteRoute()));
    await tester.pumpAndSettle();
    expect(find.text('Note body').hitTestable(), findsOneWidget);

    _navigatorOf(tester, 'Pick body').pop('picked');
    await tester.pumpAndSettle();

    expect(router.state.toString(), 'AccountRoute()');
    expect(pick.completions, ['picked']);
    expect(note.completions, [null]);
  });

  testWidgets('Navigator.pop from the placeholder closes the split', (
    tester,
  ) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(tester, account, routes: _routes(log));
    await settleAfter(tester, () => router.push(users).ignore());

    _navigatorOf(tester, 'Pick a user').pop();
    await tester.pumpAndSettle();

    expect(router.state.toString(), 'AccountRoute()');
  });
}
