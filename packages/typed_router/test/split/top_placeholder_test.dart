// A top route with a placeholder keeps its screen in its own page when
// wide: its PopScope, back button and pop stay native; the placeholder is a
// column of the frame (spec 030, behaviours 25, 26, 31; review of 030).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';
import 'package:typed_router_test/typed_router_test.dart';

import '../support/back_fixtures.dart' show predictiveBackTheme;
import '../support/operation_fixtures.dart' show ResultProbe;
import '../support/split_fixtures.dart';

class _NoteRoute extends TypedRoute<String> {
  const _NoteRoute();

  @override
  List<Object?> get fields => const [];
}

void main() {
  testWidgets(
    'a refusing PopScope on a top with a placeholder blocks back, maybePop '
    'and the gesture',
    (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        user1,
        routes: [
          usersSplit(
            log,
            userNode: userScreenNode(log, canPop: false, hasPlaceholder: true),
          ),
        ],
        theme: predictiveBackTheme,
      );
      expect(find.text('Pick a section'), findsOneWidget);

      await tester.systemBack();
      await Navigator.maybePop(tester.element(find.text('User u1 body')));
      await tester.pumpAndSettle();
      await tester.predictiveBack();

      expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('Navigator.pop with a result on a top with a placeholder pops '
      'only it, with the result', (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      users,
      routes: [
        SplitShellNode<NoParentRoute>(
          maximumColumns: columnsFor,
          children: [
            RouteNode<UsersRoute>(
              build: (context, route) => UsersScreen(log: log),
              children: [
                RouteNode<_NoteRoute>(
                  build: (context, route) => const Text('Note body'),
                  placeholder: (context, route) => const Text('Pick a line'),
                ).withParent((note) => users),
              ],
            ),
          ],
        ),
      ],
    );
    final note = ResultProbe(router.push(const _NoteRoute()));
    await tester.pumpAndSettle();
    expect(find.text('Pick a line'), findsOneWidget);

    Navigator.of(tester.element(find.text('Note body'))).pop('saved');
    await tester.pumpAndSettle();

    expect(note.completions, ['saved']);
    expect(router.state.toString(), '[UsersRoute()]');
  });

  testWidgets('a top with a placeholder has a back button when wide', (
    tester,
  ) async {
    final log = ScreenLog();
    await pumpSplitApp(
      tester,
      user1,
      routes: [
        usersSplit(log, userNode: userScreenNode(log, hasPlaceholder: true)),
      ],
    );

    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('User u1'),
          matching: find.byType(AppBar),
        ),
        matching: find.byType(BackButton),
      ),
      findsOneWidget,
    );
  });
}
