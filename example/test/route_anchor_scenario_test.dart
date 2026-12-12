import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router_example/scenarios/route_anchor_scenario.dart';

import 'support/catalogue_driver.dart';

void main() {
  testWidgets('the offer reads the section it was opened from, for one step', (
    tester,
  ) async {
    await startScenario(tester, routeAnchorScenario);

    await tapLabel(tester, 'push from gallery');
    expect(
      find.text('Offer 1 is at offer 1, opened from home / gallery'),
      findsOneWidget,
    );

    await tapLabel(tester, 'push offer 2');
    expect(
      find.text('Offer 2 is at offer 2, opened from offer 1'),
      findsOneWidget,
    );
  });

  testWidgets('go, a sheet and anchoredAt carry where they were opened from', (
    tester,
  ) async {
    await startScenario(tester, routeAnchorScenario);

    await tapLabel(tester, 'sheet from banner');
    expect(
      find.text('Sheet is at no anchor, opened from home / banner'),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tapLabel(tester, 'go from banner');
    expect(
      find.text('Offer 1 is at offer 1, opened from home / banner'),
      findsOneWidget,
    );
  });
}
