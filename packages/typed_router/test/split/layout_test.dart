// The frame of a split: typed columns for a builder of the app's own, and
// the default row (spec 030, behaviours 8–9).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/split_fixtures.dart';

/// A marker of the app's own: a route whose column is twice as wide.
abstract interface class _WideColumn {}

class _NoteRoute extends TypedRoute<void> implements _WideColumn {
  const _NoteRoute();

  @override
  List<Object?> get fields => const [];
}

double _widthOf(String text) => find
    .ancestor(of: find.text(text), matching: find.byType(Expanded))
    .evaluate()
    .first
    .size!
    .width;

void main() {
  testWidgets('a builder gets typed columns left to right and reads their '
      'markers', (tester) async {
    final log = ScreenLog();
    final seen = <List<String>>[];
    final router = await pumpSplitApp(
      tester,
      users,
      routes: [
        SplitShellNode<NoParentRoute>(
          maximumColumns: columnsFor,
          builder: (context, state, columns) {
            seen.add([for (final column in columns) '$column']);
            return Row(
              children: [
                for (final column in columns)
                  Expanded(
                    flex: column.route is _WideColumn ? 2 : 1,
                    child: column.child,
                  ),
              ],
            );
          },
          children: [
            RouteNode<UsersRoute>(
              build: (context, route) => UsersScreen(log: log),
              placeholder: (context, route) => const Text('Pick a user'),
              children: [
                RouteNode<_NoteRoute>(
                  build: (context, route) => const Text('Note body'),
                ).withParent((note) => users),
              ],
            ),
          ],
        ),
      ],
    );
    expect(seen.last, [
      'RouteColumn(UsersRoute())',
      'PlaceholderColumn(UsersRoute())',
    ]);

    await settleAfter(tester, () => router.push(const _NoteRoute()).ignore());

    expect(seen.last, [
      'RouteColumn(UsersRoute())',
      'RouteColumn(_NoteRoute())',
    ]);
    expect(_widthOf('Note body'), wideWidth * 2 / 3);
  });

  testWidgets('without a builder the last column takes the rest', (
    tester,
  ) async {
    await pumpSplitApp(
      tester,
      user1,
      width: widestWidth,
      routes: [usersSplit(ScreenLog())],
    );

    expect(_widthOf('Users body'), widestWidth / 3);
    expect(_widthOf('User u1 body'), widestWidth * 2 / 3);
  });
}
