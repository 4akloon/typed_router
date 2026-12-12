# Navigation

Operations live on the router. From a widget:

```dart
final router = TypedRouter.of(context);
```

`TypedRouter.of` does not make the widget rebuild on navigation. It
returns the router bound to `context`: equal to the router, not
identical, so a route it opens can tell where it was opened from (see
[Where a route was opened from](#where-a-route-was-opened-from)). Code
outside the widget tree (a view model, a notification handler) uses the
router instance it was given.

## Operations

They follow `Navigator` and go_router: a developer who knows either finds
the same names doing the same things.

| Operation | What it does |
|---|---|
| `go(route)` | Replaces the stack with `route` and the routes above it in the tree. Entries of the common prefix holding equal routes stay, with their screens' state, and show the new values. |
| `push(route)` | Puts `route` on top as a new entry, without its ancestors. Returns `Future<T?>` with the result it is popped with. |
| `pop([result])` | Closes the top route: a dialog or a drawer above the top page first, else the top page, which leaves its navigator at once, as with `Navigator.pop`; its `push` completes with `result`. |
| `canPop` | Whether `pop` can close something. |
| `popUntil(predicate)` | Removes entries from the top until `predicate` holds for the top route, and closes the dialogs above the page it keeps, as `Navigator.popUntil`. |
| `replace(route)` | Shows `route` in the top page, updated in place: no transition, the screen keeps its `State`. As go_router's `replace`. |
| `pushReplacement(route)` | Shows `route` in a new page in place of the top one, with a transition. As `Navigator.pushReplacement`. |
| `pushAndRemoveUntil(route, predicate)` | `popUntil`, then `push`, as one navigation. With a predicate that never holds, `route` stays alone. |
| `refresh()` | Re-runs the redirects over the whole stack. |

Every operation changes `router.state` at once. `pop` of a page on screen
takes it off its navigator at once too, as `Navigator.pop` does; the
others are shown in the next frame, as in go_router.

A navigation asked for while widgets build (from `initState`, a
`LayoutBuilder`, an observer's callback) is held until the end of the
frame, in debug and release alike, and debug reports it: `router.state`
changes then, and what the operation throws comes after the frame too (a
`push`'s future fails with it). A router not shown yet has nothing
building and navigates at once. A held navigation runs after the
post-frame callbacks registered before it in the same frame: do not mix
the two for one navigation. An operation that removes a page whose node has `onExit` asks it
first; while an `onExit` that returns a `Future` waits, the state stays as
it was (see [Back and gestures](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/back_and_gestures.md#confirming-before-leaving-onexit)). A navigation whose redirects fail (throw, loop) is reported through
`FlutterError.reportError` and leaves the state as it was.

### `go` or `push`?

- `go` is "show this place": the stack becomes what the tree says is
  above the route. Use it for top-level destinations, deep links, after
  sign-in.
- `push` is "open this over what I see": the current stack stays, the
  route goes on top, and the caller can await its result.

```dart
router.go(const MembersRoute(7));
// RoomsRoute() > RoomRoute(7) > MembersRoute(7)

router.go(const RoomsRoute());
router.push(const MembersRoute(7));
// RoomsRoute() > MembersRoute(7)
```

### `replace` or `pushReplacement`?

Both put a route in place of the top one, and the replaced route's push
completes with `null`.

- `replace` keeps the page: no transition, and the screen's `State`
  survives. Good for a filter or a step changing inside one screen. Give
  the screen `key: ValueKey(route)` if it should start fresh. When the
  new route stands in another navigator or its node makes another kind
  of page, it gets a new page, as with `pushReplacement`.
- `pushReplacement` shows a new page with its transition, as
  `Navigator.pushReplacement`.

Navigator observers hear nothing about `replace`, since the navigator only
updates a page (the same as go_router's `replace`). The router's own
listeners hear it.

## Typed results

A route declares its result type, and `push` returns it:

```dart
class EditNameRoute extends TypedRoute<String> {
  const EditNameRoute(this.current);

  final String current;

  @override
  List<Object?> get fields => [current];
}

final String? newName = await router.push(EditNameRoute(currentName));
```

The page completes it with `router.pop(text)` or the native
`Navigator.pop(context, text)`. Leaving any other way (the back button,
the iOS swipe, `go` elsewhere, a redirect, `router.dispose()`) completes it
with `null`. A value of another type than the route's is refused before
the page leaves, on `router.pop` (an `ArgumentError`) and on
`Navigator.pop` (Flutter's error) alike; the page stays, and the push
keeps waiting.

## Reading the state

`router.state` is a `TypedRouterState`: the routes on screen, bottom to
top, as an immutable value.

```dart
final state = router.state;
state.routes; // [RoomsRoute(), RoomRoute(7)]
state.top; // RoomRoute(7)
state.find<RoomRoute>(); // the nearest RoomRoute to the top, or null
state.contains<AuthArea>(); // any route of that type or marker interface
state.routeAfter(const RoomsRoute()); // the route right above it
```

Routes pushed imperatively over a page (`showDialog`,
`Navigator.push`) are not in the state.

To rebuild a widget on navigation, as `ModalRoute.of` or
`GoRouterState.of`:

```dart
@override
Widget build(BuildContext context) {
  final selected = TypedRouterState.of(context).find<RoomRoute>()?.id;
  return RoomList(selected: selected);
}
```

Outside the widget tree, listen to the router itself: it is a
`Listenable`.

## Dialogs after a navigation

`pop` takes the page off at once: a dialog shown right after it lands on
the page below.

```dart
router.pop();
showDialog(context: context, builder: buildConfirm); // on the page below
```

`go`, `push` and the other operations change `router.state` at once; the
navigator shows them in the next frame, as a declarative `Navigator` does.
A dialog shown, or a `Navigator.pop` called, in the same callback as one
of them reaches the old page (go_router has the same,
[flutter/flutter#146578](https://github.com/flutter/flutter/issues/146578)).
Take the navigator first and wait for the frame:

```dart
final navigator = Navigator.of(context);
router.push(const RoomRoute(7));
WidgetsBinding.instance.addPostFrameCallback(
  (_) => showDialog(context: navigator.context, builder: buildWelcome),
);
```

## Dialogs and navigators from outside the tree

- `router.navigator` is the root `NavigatorState`, or `null` while the
  router is not shown: `router.navigator?.overlay` for a toast service.
- `TypedRouter(navigatorKey: rootKey)` gives the root navigator a key of
  the app's own, for code that reads `rootKey.currentContext` (a service
  locator, another package), as `GoRouter(navigatorKey:)`.
- `router.navigatorOf(slot)` is the navigator of a shell or branch with
  that [navigator slot](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/shells_and_tabs.md#navigator-slots), for a dialog
  inside it. Inside the shell, `Navigator.of(context)` is that navigator
  already.

## Where a route was opened from

Mark a place in the UI (a page, a section, a button) with a
`RouteAnchor`; the route opened from below it reads the mark as its
`RouteReferrer`. The value is a type of the app's own, with `==` and
`hashCode`:

```dart
RouteAnchor<Place>(
  value: const Place(page: 'home', element: 'create'),
  child: CreateButton(), // TypedRouter.of(context).push(const EditorRoute())
)

// Anywhere on the editor:
RouteAnchor.maybeOf<Place>(context);   // where the user is: the editor's own anchor
RouteReferrer.maybeOf<Place>(context); // where it was opened from: home / create
```

- **A context below the anchor.** As with `Theme`, the widget that builds
  a `RouteAnchor` does not see it: navigate from a widget below it (or
  through a `Builder`), or anchor the screen in its node's `build`.
- **What carries it.** `go`, `push`, `replace`, `pushReplacement` and
  `pushAndRemoveUntil` of `TypedRouter.of(context)` take the nearest
  anchor of each type above `context`, read at the call; the route they
  open gets them, and only that route: not the ancestors `go` builds,
  not the entries `go` keeps (they keep their own). A redirect's target
  gets them. Flutter's `showDialog`, `showModalBottomSheet` and
  `showMenu` carry them too, as they carry the theme.
- **One step.** A route does not pass its referrer on: a route opened
  from the editor gets the editor's anchors. To pass it on, the editor
  anchors itself with it:

  ```dart
  RouteAnchor<Place>(
    value: RouteReferrer.maybeOf<Place>(context) ?? const Place(page: 'editor'),
    child: editor,
  )
  ```
- **Without a context** (a link, a notification), give the value:
  `router.anchoredAt(const Place(page: 'link')).push(const OfferRoute())`.
  It chains for more types, wins over an anchor of its type, and leaves
  `router` itself as it was.
- **What gets none.** A navigation on the router instance; `pop`,
  `popUntil`, back, `goBranch`, `resetBranch` and `refresh`;
  `MaterialPageRoute`, `CupertinoPageRoute`, `PageRouteBuilder` and the
  Cupertino popups, which Flutter gives no context (a route of the app's
  own carries them: see the README's recipe). An anchor above the root
  navigator (around `MaterialApp`) is seen on every page and is never a
  referrer.
- **A place, not data.** A deep link to the same route shows the same
  screen without a referrer: what the screen needs belongs in the route.

## Native `Navigator` calls

The router follows the navigator:

- `Navigator.pop(context, result)` on a router page pops its entry and
  completes its push with `result`.
- `Navigator.pop(context)` that would leave the router no page (on the
  only root page, on the only page inside a shell that is the only root
  page, on the root of a tab when the tabs are the only root page, or on
  that tabs page) is an error of the app: `Navigator` and go_router fail
  an assertion there. The router reports it in debug (to
  `FlutterError.reportError` and as a `LastPagePopWarning` to its
  observers) and keeps the page, made anew: its screen's state starts
  over, it keeps where it was opened from, and the push awaiting it keeps
  waiting without the popped result. A tabs page made anew starts its
  tabs not on screen over. Use `Navigator.maybePop`, or check
  `Navigator.canPop` first. `Navigator.pushReplacement` of that page with
  a route without a page is the same error, reported as a replacement:
  the page stays and the new route is closed, its push completing with
  `null`; push the route over the page instead.
- `Navigator.maybePop`, `PopScope`, back buttons in app bars and the iOS
  swipe work as with plain `Navigator` pages.
- `showDialog`, `showModalBottomSheet` and `Navigator.push` of a
  `MaterialPageRoute` work as usual. They are routes without pages:
  `router.pop()` closes them first, and they are not in `router.state`.
