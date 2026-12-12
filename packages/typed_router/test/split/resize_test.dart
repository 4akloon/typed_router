// A change of width changes only how the split shows its stack (spec 030,
// behaviours 10, 12, 13).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/observer_fixtures.dart' show LogObserver;
import '../support/split_fixtures.dart';

Finder _field(String label) =>
    find.byKey(ValueKey('$label field'), skipOffstage: false);

String _text(WidgetTester tester, String label) =>
    tester.widget<TextField>(_field(label)).controller?.text ?? '';

double _usersScroll(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(
        of: find.byKey(const ValueKey('Users list'), skipOffstage: false),
        matching: find.byType(Scrollable, skipOffstage: false),
      ),
    )
    .position
    .pixels;

void main() {
  testWidgets('crossing the width both ways recreates no screen and keeps '
      'text and scroll', (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      users,
      width: narrowWidth,
      routes: [usersSplit(log)],
    );
    await tester.enterText(_field('Users'), 'search');
    await tester.drag(
      find.byKey(const ValueKey('Users list')),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    final scroll = _usersScroll(tester);
    await settleAfter(tester, () => router.go(user1));
    await tester.enterText(_field('User u1'), 'draft');

    await resizeTo(tester, wideWidth);
    expect(find.text('Users body'), findsOneWidget);
    expect(_text(tester, 'Users'), 'search');
    expect(_text(tester, 'User u1'), 'draft');
    expect(_usersScroll(tester), scroll);

    await resizeTo(tester, narrowWidth);
    expect(find.text('Users body'), findsNothing);
    expect(_text(tester, 'Users'), 'search');
    expect(_text(tester, 'User u1'), 'draft');
    expect(_usersScroll(tester), scroll);
    expect(log.created, {'Users': 1, 'User u1': 1});
    expect(log.disposed, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the form changes in the frame of the resize', (tester) async {
    final log = ScreenLog();
    await pumpSplitApp(
      tester,
      user1,
      width: narrowWidth,
      routes: [usersSplit(log)],
    );

    tester.view.physicalSize = const Size(wideWidth, 800);
    await tester.pump();

    expect(find.text('Users body'), findsOneWidget);
    expect(find.text('User u1 body'), findsOneWidget);
  });

  testWidgets("observers hear a column's page once, never its blank page", (
    tester,
  ) async {
    final log = ScreenLog();
    final observer = LogObserver();
    final router = await pumpSplitApp(
      tester,
      user1,
      routes: [usersSplit(log)],
      observers: [observer],
    );
    observer.events.clear();

    await settleAfter(tester, () => router.push(games1).ignore());

    expect(observer.events, hasLength(1));
    expect(observer.events.single, startsWith('push'));
  });
}
