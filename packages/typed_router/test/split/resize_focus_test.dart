// Focus and hidden branches across a change of width (spec 030,
// behaviours 11–12).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import '../support/split_fixtures.dart';

class _UsersBranch {}

class _AccountBranch {}

Finder _field(String label) =>
    find.byKey(ValueKey('$label field'), skipOffstage: false);

void main() {
  testWidgets('focus in the list and in a detail survives the change of form', (
    tester,
  ) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      users,
      routes: [usersSplit(log)],
    );
    await tester.tap(_field('Users'));
    await tester.pump();
    final listFocus = FocusManager.instance.primaryFocus;
    expect(listFocus, isNotNull);

    await resizeTo(tester, narrowWidth);
    expect(FocusManager.instance.primaryFocus, same(listFocus));
    await resizeTo(tester, wideWidth);
    expect(FocusManager.instance.primaryFocus, same(listFocus));

    await settleAfter(tester, () => router.go(user1));
    await tester.tap(_field('User u1'));
    await tester.pump();
    final detailFocus = FocusManager.instance.primaryFocus;
    await resizeTo(tester, narrowWidth);
    expect(FocusManager.instance.primaryFocus, same(detailFocus));
    await resizeTo(tester, wideWidth);
    expect(FocusManager.instance.primaryFocus, same(detailFocus));
  });

  testWidgets('a split in a hidden branch shows the right form when its tab '
      'comes back', (tester) async {
    final log = ScreenLog();
    final router = await pumpSplitApp(
      tester,
      user1,
      routes: [
        StatefulShellNode(
          builder: (context, state, shell) => shell,
          branches: [
            BranchNode<_UsersBranch>(
              initial: users,
              children: [usersSplit(log)],
            ),
            BranchNode<_AccountBranch>(
              initial: account,
              children: [accountNode(log)],
            ),
          ],
        ),
      ],
    );
    await settleAfter(tester, () => router.go(account));

    await resizeTo(tester, narrowWidth);
    await settleAfter(tester, () => router.go(user1));

    expect(find.text('User u1 body'), findsOneWidget);
    expect(find.text('Users body'), findsNothing);
    await resizeTo(tester, wideWidth);
    expect(find.text('Users body'), findsOneWidget);
    expect(log.created, {'Users': 1, 'User u1': 1, 'Account': 1});
    expect(tester.takeException(), isNull);
  });
}
