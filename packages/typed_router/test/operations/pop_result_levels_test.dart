// router.pop(result) of the only page of a shell or a tab takes the level's
// page off the navigator around it, and the push awaiting the page gets the
// result, as go_router's pop.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';
import '../support/exit_fixtures.dart';
import '../support/material_page_factory.dart';
import '../support/operation_fixtures.dart';
import '../support/route_fixtures.dart';
import '../support/tabs_fixtures.dart';

/// Account, and a level that holds the note editor alone.
Future<TypedRouter> _pumpLevelApp(
  WidgetTester tester,
  TreeNode<NoParentRoute> level,
) async {
  final router = TypedRouter(
    routes: [
      RouteNode<AccountRoute>(
        build: (context, account) => const Text('Account'),
      ),
      level,
    ],
    initialRoute: account,
    pageFactory: const MaterialPageFactory(),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  return router;
}

/// The note editor, asking [log] before it leaves.
RouteNode<EditNoteRoute> _editor([ExitLog? log]) => RouteNode<EditNoteRoute>(
  build: (context, note) => const Text('Edit note'),
  onExit: log == null ? null : (context, note, target) => log.ask(note, target),
);

void main() {
  testWidgets('router.pop of the only page of a pushed shell completes its '
      'push with the result', (tester) async {
    final router = await _pumpLevelApp(
      tester,
      ShellNode<NoParentRoute>(
        builder: (context, state, navigator) => navigator,
        children: [_editor()],
      ),
    );
    final probe = ResultProbe(router.push(editNote));
    await tester.pumpAndSettle();

    router.pop('typed');
    expect(isCurrent(tester, 'Account'), isTrue);
    await tester.pumpAndSettle();

    expect(router.state.routes, const [account]);
    expect(probe.completions, ['typed']);
  });

  testWidgets('router.pop of the only page of a shell inside a pushed shell '
      'completes its push with the result', (tester) async {
    final router = await _pumpLevelApp(
      tester,
      ShellNode<NoParentRoute>(
        builder: (context, state, navigator) => navigator,
        children: [
          ShellNode<NoParentRoute>(
            builder: (context, state, navigator) => navigator,
            children: [_editor()],
          ),
        ],
      ),
    );
    final probe = ResultProbe(router.push(editNote));
    await tester.pumpAndSettle();

    router.pop('typed');
    await tester.pumpAndSettle();

    expect(router.state.routes, const [account]);
    expect(probe.completions, ['typed']);
  });

  testWidgets('router.pop of the only page of a pushed tabs page completes '
      'its push with the result', (tester) async {
    final router = await _pumpLevelApp(
      tester,
      StatefulShellNode(
        builder: (context, state, shell) => shell,
        branches: [
          BranchNode<RoomsBranch>(initial: editNote, children: [_editor()]),
        ],
      ),
    );
    final probe = ResultProbe(router.push(editNote));
    await tester.pumpAndSettle();

    router.pop('typed');
    await tester.pumpAndSettle();

    expect(router.state.routes, const [account]);
    expect(probe.completions, ['typed']);
  });

  testWidgets('a shell drawer opened while onExit was asked closes, and the '
      'push gets no result from that pop', (tester) async {
    final log = ExitLog();
    final router = await _pumpLevelApp(
      tester,
      ShellNode<NoParentRoute>(
        builder: (context, state, navigator) => Scaffold(
          drawer: const Drawer(child: Text('Menu')),
          body: navigator,
        ),
        children: [_editor(log)],
      ),
    );
    final probe = ResultProbe(router.push(editNote));
    await tester.pumpAndSettle();
    final answer = log.answerLater();

    router.pop('typed');
    await tester.pump();
    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    answer.complete(true);
    await tester.pumpAndSettle();

    expect(find.text('Menu'), findsNothing);
    expect(router.state.routes, const [account, editNote]);
    log.answer = (route) => true;
    router.go(account);
    await tester.pumpAndSettle();
    expect(probe.completions, [null]);
  });
}
