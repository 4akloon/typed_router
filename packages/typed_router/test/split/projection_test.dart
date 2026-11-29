// One stack shown as a stack on a narrow box and as its last columns on a
// wide one (spec 030, behaviours 1–7).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/split_fixtures.dart';

bool _isOnScreen(String text) =>
    find.text(text).hitTestable().evaluate().isNotEmpty;

double _widthOf(String label) => find
    .ancestor(of: find.text('$label body'), matching: find.byType(LoggedScreen))
    .evaluate()
    .single
    .size!
    .width;

void main() {
  testWidgets('narrow: one navigator, only the top page on screen', (
    tester,
  ) async {
    final log = ScreenLog();
    await pumpSplitApp(
      tester,
      user1,
      width: narrowWidth,
      routes: [usersSplit(log)],
    );

    expect(_isOnScreen('User u1 body'), isTrue);
    expect(_isOnScreen('Users body'), isFalse);
    final navigator = Navigator.of(tester.element(find.text('User u1 body')));
    expect(navigator.widget.pages, hasLength(2));
  });

  testWidgets('two columns, the first route alone: it and its placeholder', (
    tester,
  ) async {
    await pumpSplitApp(tester, users, routes: [usersSplit(ScreenLog())]);

    expect(_isOnScreen('Users body'), isTrue);
    expect(_isOnScreen('Pick a user'), isTrue);
  });

  testWidgets('two columns: a top with a placeholder is beside it, the first '
      'route alive off screen', (tester) async {
    final log = ScreenLog();
    await pumpSplitApp(
      tester,
      user1,
      routes: [
        usersSplit(log, userNode: userScreenNode(log, hasPlaceholder: true)),
      ],
    );

    expect(_isOnScreen('User u1 body'), isTrue);
    expect(_isOnScreen('Pick a section'), isTrue);
    expect(_isOnScreen('Users body'), isFalse);
    expect(find.text('Users body', skipOffstage: false), findsOneWidget);
    expect(log.disposed, isEmpty);
  });

  testWidgets('two columns of three pages: the last two, the top taking the '
      'rest', (tester) async {
    await pumpSplitApp(tester, games1, routes: [usersSplit(ScreenLog())]);

    expect(_isOnScreen('User u1 body'), isTrue);
    expect(_isOnScreen('Games u1 body'), isTrue);
    expect(_isOnScreen('Users body'), isFalse);
    expect(_widthOf('Games u1'), wideWidth / 2);
  });

  testWidgets('three columns show all three, and the placeholder after pop', (
    tester,
  ) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      games1,
      width: widestWidth,
      routes: [
        usersSplit(log, userNode: userScreenNode(log, hasPlaceholder: true)),
      ],
    );
    expect(_isOnScreen('Users body'), isTrue);
    expect(_isOnScreen('User u1 body'), isTrue);
    expect(_isOnScreen('Games u1 body'), isTrue);

    await settleAfter(tester, router.pop);

    expect(_isOnScreen('Users body'), isTrue);
    expect(_isOnScreen('User u1 body'), isTrue);
    expect(_isOnScreen('Pick a section'), isTrue);
  });

  testWidgets('a single page without a placeholder takes the whole width', (
    tester,
  ) async {
    final log = ScreenLog();
    await pumpSplitApp(
      tester,
      account,
      routes: [
        SplitShellNode<NoParentRoute>(
          maximumColumns: columnsFor,
          children: [accountNode(log)],
        ),
      ],
    );

    expect(_widthOf('Account'), wideWidth);
  });

  testWidgets('maximumColumns receives the size of the split, not of the '
      'window', (tester) async {
    final sizes = <Size>[];
    await pumpSplitApp(
      tester,
      user1,
      width: 1000,
      routes: [
        ShellNode<NoParentRoute>(
          builder: (context, state, navigator) => Row(
            children: [
              const SizedBox(width: 200, child: Text('Rail')),
              Expanded(child: navigator),
            ],
          ),
          children: [
            usersSplit(
              ScreenLog(),
              maximumColumns: (size) {
                sizes.add(size);
                return columnsFor(size);
              },
            ),
          ],
        ),
      ],
    );

    expect(sizes.last, const Size(800, 800));
    expect(_isOnScreen('Users body'), isFalse);
    expect(_isOnScreen('User u1 body'), isTrue);
  });
}
