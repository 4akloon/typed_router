# Observers and analytics

There are two ways to watch navigation: Flutter's `NavigatorObserver`,
for tools that take one (Sentry, analytics SDKs), and a
`TypedRouterObserver`, for typed events: every change of the router's
state with its kind, every failed navigation, and warnings in debug
builds.

## `NavigatorObserver`s

```dart
final router = TypedRouter(
  routes: routes,
  initialRoute: const HomeRoute(),
  pageFactory: const MaterialPageFactory(),
  observers: [SentryNavigatorObserver(), analyticsObserver],
);
```

- The observers watch the root navigator and, as go_router's do, the
  navigators of shells and tabs branches too. Every event reaches them:
  push, pop, remove, replace, change of top, the start and end of a user
  gesture. For every event, the observer's `navigator` is the root one.
- Pages carry their node's `name` as `RouteSettings.name`. Name the nodes
  that analytics should see:

  ```dart
  RouteNode<RoomRoute>(
    name: 'room',
    build: (context, room) => RoomScreen(id: room.id),
  )
  ```

  A name is a label, not an address: navigation goes by route values,
  so nodes may share a name, and a node without a name is fine.
- `replace` updates the top page in place, so observers hear nothing, as
  with go_router's `replace`. `pushReplacement` is a new page and is
  heard.
- When a shell or tabs page leaves, the router closes the dialogs and
  other routes without a page left in its navigators, deepest first, so
  their `Future`s complete with `null`: observers hear them as
  `didRemove`, not `didPop`. The pages there go with the navigator and
  are not heard, as with go_router; the shell's or tabs' page is heard
  leaving the root navigator.
- Pass a `NavigatorObserver` to one router only: Flutter attaches an
  observer to one navigator at a time, and the router manages that for
  its nested navigators.

## Typed events: `TypedRouterObserver`

`TypedRouterObserver` is the router's counterpart of `NavigatorObserver`:
extend it, override what you need, and pass it to the router.

```dart
class AppRouterObserver extends TypedRouterObserver {
  AppRouterObserver(this._router);

  // The router is made with this observer, so it comes later.
  final TypedRouter Function() _router;

  @override
  void didNavigate(NavigationChange change) {
    if (change.kind.isReturn) return;
    analytics.navigationInitiated(
      from: _router().nameOf(change.previous.top),
      to: _router().nameOf(change.next.top),
    );
  }

  @override
  void didFail(NavigationFailure failure) => crashReporter.capture(
    failure.error,
    failure.stackTrace,
    extra: {'to': '${failure.target.top}', 'kind': failure.kind.name},
  );
}

late final TypedRouter router;
router = TypedRouter(
  // ...
  routerObservers: [AppRouterObserver(() => router)],
);
```

- **`didNavigate(change)`** comes once per change of `router.state`, with
  `previous`, `next` and `kind`: the operation (`go`, `push`, `pop`,
  `replace`, ...), `back` for a page closed past the router (the back
  button, the gestures, `Navigator.pop`, a `BackButton`), `branchSwitch`
  and `branchReset` for tabs, `recheck` for the redirects checking the
  stack. A redirect has the kind of the operation it redirected.
  `kind.isReturn` is true for `pop`, `popUntil` and `back`. It comes before
  the router's listeners hear, and `router.state` is already `next`; a
  change made while widgets build comes after the frame. A change that
  only gives the pages equal routes anew (`go` to an equal route, a
  re-check that keeps every route) is no navigation: the listeners hear it,
  so the screens get the new value, and `didNavigate` does not come.
  `pushReplacement` with an equal route is a navigation.
- **`didFail(failure)`** comes when a navigation fails and the state stays:
  a `RedirectFailure` (a redirect threw, or a `RedirectChainError`) or an
  `ExitFailure` (an `onExit` threw). The error still goes to
  `FlutterError.reportError` too, so a crash reporter on
  `FlutterError.onError` sees it with or without an observer.
- **`didWarn(warning)`** comes in debug builds only: a navigation asked for
  while widgets build, a `RouteNode` without a name (when the router is
  built), a closure, `List`, `Set` or `Map` among a route's `fields` (once
  per route type), a `Navigator.pop` of the router's last page, or its
  replacement with a route without a page (`LastPagePopWarning`). Release
  builds skip the checks.

An observer that throws is reported, and the others and the listeners
still hear. An observer may navigate, as a listener may: `didFail` can go
to an error screen.

The library prints nothing. To see the warnings in the console, log them
in an observer of your own:

```dart
class DebugLogObserver extends TypedRouterObserver {
  @override
  void didNavigate(NavigationChange change) => debugPrint('$change');

  @override
  void didWarn(RouterWarning warning) => debugPrint('$warning');
}
```

## Listening to the router

The router is also a `Listenable` and calls its listeners after every
navigation that changes `router.state`:

```dart
router.addListener(() {
  final top = router.state.top;
  analytics.logScreen(switch (top) {
    RoomRoute(:final id) => 'room/$id',
    RoomsRoute() => 'rooms',
    _ => 'other',
  });
});
```

The listener gets typed routes, sees `go`, `replace` and tab switches
alike, and does not depend on page names. Routes pushed imperatively
(`showDialog`) are not in the state; observers see those.

The same name observers see comes from `router.nameOf(route)`, for any
route of the tree, on screen or not:

```dart
router.addListener(() {
  clarity.setScreenName(router.nameOf(router.state.top) ?? 'unnamed');
});
```

Prefer a `switch` on route types or the node's `name` over
`route.toString()` or `runtimeType` for anything stable: type names are
minified on the web and obfuscated in release builds.
