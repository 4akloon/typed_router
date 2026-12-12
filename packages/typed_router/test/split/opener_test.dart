// A native pop of a split's page from a column of the frame gives its
// result to the split's bottom route, also when the split starts with a
// shell (spec 030, behaviour 28; review of 030).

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

void main() {
  testWidgets('a split that starts with a shell gives a native pop result of '
      'its page to its bottom route', (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      account,
      routes: [
        accountNode(log),
        SplitShellNode<NoParentRoute>(
          maximumColumns: columnsFor,
          children: [
            ShellNode<NoParentRoute>(
              builder: (context, state, navigator) => navigator,
              children: [
                RouteNode<_PickRoute>(
                  build: (context, route) => const Text('Pick body'),
                ),
              ],
            ),
            RouteNode<_NoteRoute>(
              build: (context, route) => const Text('Note body'),
              placeholder: (context, route) => const Text('Pick a line'),
            ),
          ],
        ),
      ],
    );
    final pick = ResultProbe(router.push(const _PickRoute()));
    await tester.pumpAndSettle();
    router.push(const _NoteRoute()).ignore();
    await tester.pumpAndSettle();

    Navigator.of(tester.element(find.text('Pick a line'))).pop('picked');
    await tester.pumpAndSettle();

    expect(router.state.toString(), 'AccountRoute()');
    expect(pick.completions, ['picked']);
  });
}
