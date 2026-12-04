// The window of a split: which columns are on screen, which holds the
// navigator and which screens stand in the frame (spec 030, decisions 3–7).

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/src/split/split_window.dart';
import 'package:typed_router/src/state/navigation_entry.dart';

import '../support/split_fixtures.dart';

void main() {
  final usersEntry = NavigationEntry(users);
  final userEntry = NavigationEntry(user1);
  final gamesEntry = NavigationEntry(games1);

  test('fewer than two columns is a stack with nothing in the frame', () {
    final window = SplitWindow([
      ScreenColumnItem(usersEntry),
      PlaceholderColumnItem(usersEntry),
    ], maximumColumns: 1);

    expect(window.isSideBySide, isFalse);
    expect(window.inFrame, isEmpty);
    expect(window.visible, [window.navigatorColumn]);
  });

  test('the top holds the navigator, its placeholder stands right of it', () {
    final items = [
      ScreenColumnItem(usersEntry),
      ScreenColumnItem(userEntry),
      PlaceholderColumnItem(userEntry),
    ];
    final window = SplitWindow(items, maximumColumns: 2);

    expect(window.visible, items.skip(1));
    expect(window.navigatorColumn, items[1]);
    expect(window.inFrame, isEmpty);
    expect(window.firstVisible, 1);
  });

  test('a top without a placeholder is the last column, the page under it '
      'in the frame', () {
    final window = SplitWindow([
      ScreenColumnItem(usersEntry),
      ScreenColumnItem(userEntry),
      ScreenColumnItem(gamesEntry),
    ], maximumColumns: 2);

    expect(window.inFrame, [userEntry]);
    expect(window.firstVisible, 1);
  });

  test('three columns show the last three', () {
    final window = SplitWindow([
      ScreenColumnItem(usersEntry),
      ScreenColumnItem(userEntry),
      ScreenColumnItem(gamesEntry),
    ], maximumColumns: 3);

    expect(window.inFrame, [usersEntry, userEntry]);
    expect(window.firstVisible, 0);
  });

  test('a single page without a placeholder has nothing in the frame', () {
    final window = SplitWindow([
      ScreenColumnItem(usersEntry),
    ], maximumColumns: 2);

    expect(window.isSideBySide, isTrue);
    expect(window.inFrame, isEmpty);
    expect(window.firstVisible, 0);
  });

  test('a nested level on top holds the navigator', () {
    final items = [ScreenColumnItem(usersEntry), LevelColumnItem(userEntry)];
    final window = SplitWindow(items, maximumColumns: 2);

    expect(window.inFrame, [usersEntry]);
    expect(window.navigatorColumn, items.last);
  });
}
