// Reading anchors and referrers: what maybeOf finds, by type, and when its
// readers rebuild.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/anchor_fixtures.dart';

/// Shows the anchor and the referrer of [Place] it reads; counts its
/// builds in [builds] when given.
class _Reader extends StatelessWidget {
  const _Reader([this.builds]);

  final List<int>? builds;

  @override
  Widget build(BuildContext context) {
    builds?.add(0);
    return Text(
      'at ${RouteAnchor.maybeOf<Place>(context)} '
      'from ${RouteReferrer.maybeOf<Place>(context)}',
    );
  }
}

/// An anchor of the app's own type; maybeOf does not find it.
class _OwnAnchor extends RouteAnchor<Place> {
  const _OwnAnchor({required super.value, required super.child});
}

Widget _directional(Widget child) =>
    Directionality(textDirection: TextDirection.ltr, child: child);

void main() {
  testWidgets('maybeOf without an anchor or referrer above is null', (
    tester,
  ) async {
    await tester.pumpWidget(_directional(const _Reader()));

    expect(find.text('at null from null'), findsOneWidget);
  });

  testWidgets('maybeOf of one type does not see another', (tester) async {
    await tester.pumpWidget(
      _directional(
        const RouteAnchor<Mode>(
          value: Mode('edit'),
          child: RouteReferrer<Mode>(
            value: Mode('view'),
            child: _Reader(),
          ),
        ),
      ),
    );

    expect(find.text('at null from null'), findsOneWidget);
    final context = tester.element(find.byType(_Reader));
    expect(RouteAnchor.maybeOf<Mode>(context), const Mode('edit'));
    expect(RouteReferrer.maybeOf<Mode>(context), const Mode('view'));
  });

  testWidgets('readers rebuild only when the value changes by ==', (
    tester,
  ) async {
    final builds = <int>[];
    final reader = _Reader(builds);
    Widget app(Place place) => _directional(
      RouteAnchor<Place>(
        value: place,
        child: RouteReferrer<Place>(value: place, child: reader),
      ),
    );

    await tester.pumpWidget(app(const Place('home')));
    // An equal value in a new instance.
    // ignore: prefer_const_constructors
    await tester.pumpWidget(app(Place('home')));

    expect(builds, hasLength(1));

    await tester.pumpWidget(app(const Place('feed')));

    expect(builds, hasLength(2));
    expect(find.text('at feed from feed'), findsOneWidget);
  });

  testWidgets('maybeOf does not find a subclass', (tester) async {
    await tester.pumpWidget(
      _directional(
        const _OwnAnchor(value: Place('home'), child: _Reader()),
      ),
    );

    expect(find.text('at null from null'), findsOneWidget);
  });

  testWidgets('a referrer put up in a test is read by the screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      _directional(
        const RouteReferrer<Place>(
          value: Place('home', 'create'),
          child: ProbeScreen('offer'),
        ),
      ),
    );

    expect(find.text('offer from home/create'), findsOneWidget);
  });
}
