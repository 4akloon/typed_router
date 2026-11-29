import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router_example/scenarios/split_rooms_scenario.dart';
import 'package:typed_router_example/scenarios/split_tabs_scenario.dart';

import 'support/catalogue_driver.dart';

void _useWidth(WidgetTester tester, double width) {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
}

bool _isOnScreen(String text) =>
    find.text(text).hitTestable().evaluate().isNotEmpty;

void main() {
  testWidgets('a room opens beside the rooms and its members shift the '
      'columns', (tester) async {
    _useWidth(tester, 1200);
    await startScenario(tester, splitRoomsScenario);
    expect(_isOnScreen('Pick a room'), isTrue);

    await tester.tap(find.text('Room 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Room 5'));
    await tester.pumpAndSettle();
    expect(shownState(tester), '[SplitRoomsRoute() > SplitRoomRoute(5)]');
    expect(_isOnScreen('Rooms'), isTrue);
    await tapLabel(tester, 'members');
    expect(_isOnScreen('Rooms'), isFalse);
    expect(_isOnScreen('Members of room 5'), isTrue);
    await tapLabel(tester, 'System back');

    tester.view.physicalSize = const Size(500, 900);
    await tester.pumpAndSettle();
    expect(_isOnScreen('Rooms'), isFalse);
    await tapLabel(tester, 'System back');

    expect(shownState(tester), '[SplitRoomsRoute()]');
    expect(_isOnScreen('Rooms'), isTrue);
  });

  testWidgets('a user’s games shift the columns and Esc closes them', (
    tester,
  ) async {
    _useWidth(tester, 1200);
    await startScenario(tester, splitTabsScenario);
    await tester.tap(find.text('User 2'));
    await tester.pumpAndSettle();
    await tapLabel(tester, 'games');
    expect(shownState(tester), contains('SplitGamesRoute(2)'));
    expect(_isOnScreen('Games of user 2'), isTrue);
    // The users list (its last tile) shifted out of the row.
    expect(_isOnScreen('User 5'), isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(shownState(tester), contains('SplitUserRoute(2)]'));

    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Users').last);
    await tester.pumpAndSettle();
    expect(_isOnScreen('User 2'), isTrue);
    expect(shownState(tester), contains('SplitUserRoute(2)]'));
  });
}
