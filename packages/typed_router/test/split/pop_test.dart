// Navigator.pop in the navigator's column does what it does in a stack:
// the page pops with its result (spec 030, behaviour 26).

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

NavigatorState _navigatorOf(WidgetTester tester, String text) =>
    Navigator.of(tester.element(find.text(text)));

void main() {
  for (final (form, width) in [('wide', wideWidth), ('narrow', narrowWidth)]) {
    testWidgets('$form: Navigator.pop with a result in a detail completes its '
        'push', (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        user1,
        width: width,
        routes: [
          SplitShellNode<NoParentRoute>(
            maximumColumns: columnsFor,
            children: [
              RouteNode<UsersRoute>(
                build: (context, route) => UsersScreen(log: log),
                children: [
                  userScreenNode(log).withParent((user) => users),
                  RouteNode<_NoteRoute>(
                    build: (context, route) => const Text('Note body'),
                  ).withParent((note) => users),
                ],
              ),
            ],
          ),
        ],
      );
      final note = ResultProbe(router.push(const _NoteRoute()));
      await tester.pumpAndSettle();

      _navigatorOf(tester, 'Note body').pop('saved');
      await tester.pumpAndSettle();

      expect(note.completions, ['saved']);
      expect(router.state.toString(), '[UsersRoute() > UserRoute(u1)]');
    });
  }

  for (final (form, width) in [('wide', wideWidth), ('narrow', narrowWidth)]) {
    testWidgets('$form: Navigator.pop with a result from the list completes '
        "the list's push", (tester) async {
      final log = ScreenLog();
      final router = await pumpSplitApp(
        tester,
        account,
        width: width,
        routes: [
          accountNode(log),
          SplitShellNode<NoParentRoute>(
            maximumColumns: columnsFor,
            children: [
              RouteNode<_PickRoute>(
                build: (context, route) => const Text('Pick body'),
              ),
            ],
          ),
        ],
      );
      final pick = ResultProbe(router.push(const _PickRoute()));
      await tester.pumpAndSettle();

      _navigatorOf(tester, 'Pick body').pop('picked');
      await tester.pumpAndSettle();

      expect(router.state.toString(), 'AccountRoute()');
      expect(pick.completions, ['picked']);
    });
  }
}
