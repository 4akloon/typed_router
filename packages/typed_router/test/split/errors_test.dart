// An exception in the app's split callbacks is a build error, and the
// navigation state stays as it was (spec 030, behaviour 39).

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/split_fixtures.dart';

/// Makes the split of one case.
typedef _SplitOf = SplitShellNode<NoParentRoute> Function(ScreenLog log);

void main() {
  final cases = <String, _SplitOf>{
    'maximumColumns': (log) => usersSplit(
      log,
      maximumColumns: (size) =>
          columnsFor(size) > 1 ? throw StateError('columns') : 1,
    ),
    'the builder': (log) => usersSplit(
      log,
      builder: (context, state, columns) => columns.length == 1
          ? columns.single.child
          : throw StateError('builder'),
    ),
    'a placeholder': (log) => SplitShellNode<NoParentRoute>(
      maximumColumns: columnsFor,
      children: [
        RouteNode<UsersRoute>(
          build: (context, route) => UsersScreen(log: log),
          placeholder: (context, route) => throw StateError('placeholder'),
        ),
      ],
    ),
  };
  for (final MapEntry(key: name, value: split) in cases.entries) {
    testWidgets('an exception in $name leaves the state unchanged', (
      tester,
    ) async {
      final router = await pumpSplitApp(
        tester,
        users,
        width: narrowWidth,
        routes: [split(ScreenLog())],
      );

      await resizeTo(tester, wideWidth);

      expect(tester.takeException(), isA<StateError>());
      expect(router.state.toString(), '[UsersRoute()]');
    });
  }
}
