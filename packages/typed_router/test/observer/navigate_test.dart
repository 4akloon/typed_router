// didNavigate: one change per committed state, with its kind, before the
// router's listeners hear.

import 'package:flutter_test/flutter_test.dart';
import 'package:typed_router/typed_router.dart';

import '../support/app_fixtures.dart';

import '../support/operation_fixtures.dart';
import '../support/router_observer_fixtures.dart';

void main() {
  testWidgets('every operation reports one change with its kind, previous '
      'and next state', (tester) async {
    final observer = RecordingObserver();
    final router = await pumpObservedApp(tester, observer);
    observer.changes.clear();

    Future<void> settle(void Function() navigate) {
      navigate();
      return tester.pumpAndSettle();
    }

    await settle(() => router.go(room7));
    await settle(() => router.push(room8).ignore());
    await settle(() => router.replace(editNote).ignore());
    await settle(() => router.pushReplacement(room8).ignore());
    await settle(router.pop);
    await settle(() => router.push(room8).ignore());
    await settle(() => router.popUntil((route) => route == rooms));
    await settle(
      () => router.pushAndRemoveUntil(room7, (route) => false).ignore(),
    );

    expect(observer.kinds, const [
      NavigationKind.go,
      NavigationKind.push,
      NavigationKind.replace,
      NavigationKind.pushReplacement,
      NavigationKind.pop,
      NavigationKind.push,
      NavigationKind.popUntil,
      NavigationKind.pushAndRemoveUntil,
    ]);
    final [first, second, ...] = observer.changes;
    expect(first.previous.routes, const [rooms]);
    expect(first.next.routes, const [rooms, room7]);
    expect(second.previous, same(first.next));
    expect(observer.changes.last.next, same(router.state));
  });

  testWidgets('a redirected go is go, with next after the redirect', (
    tester,
  ) async {
    final observer = RecordingObserver();
    final router = await pumpObservedApp(
      tester,
      observer,
      redirect: (context, target) => target.top == room8 ? room7 : null,
    );
    observer.changes.clear();

    router.go(room8);
    await tester.pumpAndSettle();

    expect(observer.kinds, const [NavigationKind.go]);
    expect(observer.changes.single.next.routes, const [rooms, room7]);
  });

  testWidgets('an operation that changes nothing reports nothing', (
    tester,
  ) async {
    final observer = RecordingObserver();
    final router = await pumpObservedApp(tester, observer);
    observer.changes.clear();

    router.go(rooms);
    await tester.pumpAndSettle();

    expect(observer.changes, isEmpty);
  });

  testWidgets('observers hear before the router\'s listeners, and '
      'router.state is already next', (tester) async {
    final heard = <String>[];
    late TypedRouter router;
    final observer = _OrderObserver(
      (change) => heard.add(
        'observer, state is next: '
        '${identical(router.state, change.next)}',
      ),
    );
    router = await pumpObservedApp(tester, observer);
    router.addListener(() => heard.add('listener'));

    router.push(room7).ignore();

    expect(heard, ['observer, state is next: true', 'listener']);
  });

  test('isReturn is true exactly for pop, popUntil and back', () {
    expect(
      [
        for (final kind in NavigationKind.values)
          if (kind.isReturn) kind,
      ],
      const [NavigationKind.pop, NavigationKind.popUntil, NavigationKind.back],
    );
  });

  testWidgets('a navigation from inside didNavigate is heard after the change '
      'that caused it, by every observer and listener in order', (
    tester,
  ) async {
    final heard = <String>[];
    late TypedRouter router;
    final first = _OrderObserver((change) {
      heard.add('first ${change.kind.name}');
      if (change.kind == NavigationKind.go) router.push(room8).ignore();
    });
    final second = _OrderObserver(
      (change) => heard.add('second ${change.kind.name}'),
    );
    router = TypedRouter(
      routes: appRoutes,
      initialRoute: rooms,
      pageFactory: const TestPageFactory(),
      routerObservers: [first, second],
    );
    addTearDown(router.dispose);
    router.addListener(() => heard.add('listener'));

    router.go(room7);

    expect(heard, [
      'first go',
      'second go',
      'listener',
      'first push',
      'second push',
      'listener',
    ]);
  });
}

/// Hands every change to [_heard].
class _OrderObserver extends RecordingObserver {
  _OrderObserver(this._heard);

  final void Function(NavigationChange change) _heard;

  @override
  void didNavigate(NavigationChange change) => _heard(change);
}
