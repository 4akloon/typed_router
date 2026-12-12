# Migrating from go_router

typed_router keeps go_router's model: a declarative route tree,
redirects, `refreshListenable`, shells, stateful tabs, navigator keys, the
same operation names. What changes is identity: **a route is a typed
value, not a location string**. Most of a migration is replacing paths
with route classes; the structure of the tree and the screens stay.

## What you gain

- **No strings, no code generation.** A route is a class with fields.
  There is no path template to keep in sync, no `pathParameters['id']` to
  parse, no `build_runner` step as with `go_router_builder`.
- **The tree is checked by the compiler.** A child builds its parent from
  its own fields (`withParent`), so `go(MembersRoute(7))` builds
  `RoomsRoute() > RoomRoute(7) > MembersRoute(7)`, and a child under the
  wrong parent does not compile. The rest (duplicates, a missing initial
  route, a navigator slot in the wrong place) fails when the router is
  built, not on the first navigation.
- **Results are typed.** `TypedRoute<Color>` makes `push` a
  `Future<Color?>`, without a type argument to repeat at every call.
- **No `extra`.** Every parameter is a field of the route, compared by
  value; nothing is lost and nothing needs an `extra` codec.
- **Typed redirects.** A redirect reads a `TypedRouterState`
  (`target.contains<AuthArea>()`, `target.find<RoomRoute>()`) and returns
  a route. A return target is a field: `SignInRoute(returnTo: target.top)`.
- **Branches by type.** Tabs are `BranchNode<RoomsBranch>`, switched with
  `goBranch<RoomsBranch>()`; reordering tabs does not break index-based
  code.
- **Platform back in nested navigators.** The back button, the predictive
  back gesture and the iOS swipe go to the page on screen inside shells
  and tabs, with `PopScope` honoured, and there is a test package to
  prove it.
- **Design-system neutral.** The core depends on `flutter/widgets.dart`
  only; pages come from a factory the app owns.
- **No global state.** Several routers can live in one process; the
  router is an object you pass around and can fake.

## What is not there (yet)

Check these before you migrate:

- **URLs and the web.** The router neither reads nor reports URLs: no
  browser address bar, no browser history, no path-based deep links. The
  app turns incoming links into routes itself (see
  [Recipes](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/recipes.md#links-and-notifications)). If your app is a web
  app that relies on URLs, stay on go_router for now.
- **State restoration** of the navigation stack.

## Concepts side by side

| go_router | typed_router |
|---|---|
| `GoRouter(routes:, initialLocation:)` | `TypedRouter(routes:, initialRoute:, pageFactory:)` |
| `GoRouter(navigatorKey: rootKey)` | `TypedRouter(navigatorKey: rootKey)`: `rootKey.currentContext` works as before |
| `GoRoute(path: 'rooms/:id', builder:)` | a `RoomRoute` class + `RouteNode<RoomRoute>(build:)` |
| nested `routes:` | `children:`, each child with `.withParent(...)` |
| `state.pathParameters['id']`, query parameters, `extra` | fields of the route: `room.id`; callbacks and payloads as members outside `fields` |
| `go_router_builder`: `@TypedGoRoute`, `GoRouteData` | `TypedRoute`, no code generation |
| `GoRoute(name:)` + `goNamed` | `RouteNode(name:)`, for observers and errors only; navigation goes by values |
| `GoRouter.of(context).state.name`, `topRoute.name` | `router.nameOf(router.state.top)`; `router.nameOf(route)` for any route |
| `pageBuilder:` (`CustomTransitionPage`) | `pageFactory:` on the node |
| `context.go('/rooms/7')` | `TypedRouter.of(context).go(const RoomRoute(7))` |
| `context.push<T>(...)` | `push(route)`, typed by the route |
| `context.pop(result)` | `pop(result)` or `Navigator.pop(context, result)` |
| `context.replace(...)` | `replace(route)` |
| `context.pushReplacement(...)` | `pushReplacement(route)` |
| `context.canPop()` | `canPop` |
| `GoRouter.of(context)` | `TypedRouter.of(context)` |
| `GoRouterState.of(context)` | `TypedRouterState.of(context)` |
| `InheritedGoRouter` (fake router in tests) | `TypedRouterScope` |
| `redirect: (context, state) => '/sign-in'` | `redirect: (context, target) => const SignInRoute(...)` |
| `GoRoute(redirect:)` | `RouteNode(redirect: (context, route, target) => ...)` |
| `refreshListenable`, `redirectLimit` | the same |
| `errorBuilder` | `errorBuilder: (context, error) => ...` |
| `observers` | `observers`: they also hear shell and branch navigators |
| `ShellRoute(builder: (context, state, child))` | `ShellNode(builder: (context, state, navigator))` |
| `ShellRoute` + your own list \| detail scaffold | `SplitShellNode(maximumColumns:)` with `RouteNode(placeholder:)`: Miller columns wide, a real stack narrow |
| `StatefulShellRoute.indexedStack` | `StatefulShellNode` |
| `StatefulShellBranch(initialLocation:)` | `BranchNode<B>(initial:)` |
| `navigationShell.goBranch(index)` | `shell.goBranchAt(index)` or `shell.goBranch<B>()` |
| `goBranch(index, initialLocation: true)` | `shell.resetBranchAt(index)` or `shell.resetBranch<B>()` |
| `StatefulShellRoute(navigatorContainerBuilder:)` | `shell.navigators` laid out in the builder |
| `parentNavigatorKey: rootNavigatorKey` | `parentNavigatorSlot: NavigatorSlot.root` |
| `navigatorKey:` on a shell or branch | `navigatorSlot: NavigatorSlot()`; `router.navigatorOf(slot)` |
| `GoRoute(onExit:)` | `RouteNode(onExit:)`, with the target state (see below) |
| `debugLogDiagnostics` | a `TypedRouterObserver` that logs `didNavigate` and `didWarn` (the library prints nothing) |
| `onException` | no unknown locations here (routes are values); a failed redirect or `onExit` reaches `TypedRouterObserver.didFail`, the state stays as it was, and `didFail` may navigate |

## Step by step

### 1. Turn each `GoRoute` into a route class

Every path parameter, query parameter and `extra` becomes a field:

```dart
// go_router: GoRoute(path: ':id', ...) under '/rooms',
// read with int.parse(state.pathParameters['id']!)
class RoomRoute extends TypedRoute<void> {
  const RoomRoute(this.id, {this.highlight});

  final int id;
  final MessageId? highlight; // was a query parameter

  @override
  List<Object?> get fields => [id, highlight];
}
```

A route that returns a value extends `TypedRoute<ThatValue>`.

An `extra` that is a callback or a payload without `==` (a closure, a
`List`, a mutable object) does not become a field: keep it as a plain
member of the class, out of `fields`. A field without value equality makes
equal routes unequal: every `go` builds a new page and a redirect that
returns a copy never lets the route through (see
[Routes and the tree](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/routes_and_tree.md#routes)).

```dart
class EditorRoute extends TypedRoute<void> {
  const EditorRoute(this.id, {required this.onSave}); // onSave was extra

  final int id;
  final void Function(String text) onSave;

  @override
  List<Object?> get fields => [id];
}
```

If you use `go_router_builder`, the `GoRouteData` classes already are
this: keep their fields, extend `TypedRoute` instead, move `build` to the
node, and delete the `@TypedGoRoute` annotations, the generated mixins
(`with _$RoomRouteData`) and the generated part.

### 2. Rebuild the tree

The tree keeps its shape. Paths become types, and each child says how to
build its parent:

```dart
// go_router
GoRoute(
  path: '/rooms',
  builder: (context, state) => const RoomsScreen(),
  routes: [
    GoRoute(
      path: ':id',
      builder: (context, state) =>
          RoomScreen(id: int.parse(state.pathParameters['id']!)),
    ),
  ],
)

// typed_router
RouteNode<RoomsRoute>(
  build: (context, rooms) => const RoomsScreen(),
  children: [
    RouteNode<RoomRoute>(
      build: (context, room) => RoomScreen(id: room.id),
    ).withParent((room) => const RoomsRoute()),
  ],
)
```

A route that go_router reached from two places (two paths to one screen)
becomes two route types whose nodes build the same widget.

### 3. Pick a page factory

`builder:` gave you the platform's default page; here the router's
`pageFactory` does it. Copy the Material or Cupertino recipe from
[Page factories](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/page_factories.md). A `pageBuilder:` with a
`CustomTransitionPage` becomes a node's own `pageFactory`. A factory
builds `Page<T>` in `createPage<T>` and passes `request.key` and
`request.name` on; a page and route class of your own takes `<T>` too.

### 4. Replace the calls

```dart
// go_router
context.go('/rooms/7');
context.push('/rooms/7/members');
final color = await context.push<Color>('/pick-color');
context.pop(Colors.teal);

// typed_router
final router = TypedRouter.of(context);
router.go(const RoomRoute(7));
router.push(const MembersRoute(7));
final color = await router.push(const PickColorRoute());
router.pop(Colors.teal);
```

Search for `context.go`, `context.push`, `goNamed`, `pushNamed`,
`GoRouter.of` and `GoRouterState.of`; the compiler finds the rest once
go_router is removed. While both packages are imported in one file, hide
one `TypedRoute`: both export a type of that name.

```dart
import 'package:go_router/go_router.dart' hide TypedRoute;
import 'package:typed_router/typed_router.dart';
```

### 5. Rewrite the redirects

Location checks become type checks. A marker interface replaces a list of
prefixes:

```dart
// go_router
redirect: (context, state) {
  final needsSignIn = state.matchedLocation.startsWith('/account');
  if (needsSignIn && !session.isSignedIn) {
    return '/sign-in?from=${state.matchedLocation}';
  }
  return null;
},

// typed_router
redirect: (context, target) => switch (target.top) {
  _ when target.contains<AuthArea>() && !session.isSignedIn =>
    SignInRoute(returnTo: target.top),
  SignInRoute(:final returnTo) when session.isSignedIn => returnTo,
  _ => null,
},
```

As in go_router, redirects run on `go`, `push` and the other forward
navigations and again on `refreshListenable`; unlike go_router, not on
`pop` (see [Redirects](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/redirects.md#when-redirects-run)). Redirects are synchronous functions: load what they
read (the session) before the router is shown.

### 6. Shells and tabs

`ShellRoute` becomes `ShellNode`; the builder gets the navigator instead
of `child`. `StatefulShellRoute.indexedStack` becomes `StatefulShellNode`
with a type per branch:

```dart
// go_router
StatefulShellRoute.indexedStack(
  builder: (context, state, navigationShell) =>
      HomeScaffold(shell: navigationShell),
  branches: [
    StatefulShellBranch(routes: [roomsRoute]),
    StatefulShellBranch(routes: [profileRoute]),
  ],
)

// typed_router
StatefulShellNode(
  builder: (context, state, shell) => HomeScaffold(shell: shell),
  branches: [
    BranchNode<RoomsBranch>(initial: const RoomsRoute(), children: [roomsNode]),
    BranchNode<ProfileBranch>(
      initial: const ProfileRoute(),
      children: [profileNode],
    ),
  ],
)
```

`initial` is required: go_router's default initial location (the first
route of the branch) is written out. Navigator keys become
`NavigatorSlot`s; see [Shells and tabs](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/shells_and_tabs.md).

### 7. `onExit`

`GoRoute(onExit:)` becomes `RouteNode(onExit:)`. It also gets the route
and the state the navigation would show:

```dart
// go_router
GoRoute(path: 'draft', onExit: (context, state) => confirmLeaving(context))

// typed_router
RouteNode<DraftRoute>(
  build: (context, draft) => const DraftScreen(),
  onExit: (context, draft, target) => confirmLeaving(context),
)
```

It differs where go_router's would surprise: a re-check of the stack
(`refreshListenable`, `refresh()`) does not ask, so a sign-out is not held;
the page does not take the back gesture, rather than swiping away and
coming back; and a newer navigation while a `Future` waits wins. See
[Back and gestures](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/back_and_gestures.md#confirming-before-leaving-onexit).

### 8. Links

If go_router parsed your deep links, write the mapping from a link to a
route yourself and call `router.go(route)` (see
[Recipes](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/recipes.md#links-and-notifications)). The initial link becomes
`initialRoute`.

### 9. Tests

Assertions on locations become assertions on values:

```dart
// go_router
expect(router.routerDelegate.currentConfiguration.uri.path, '/rooms/7');

// typed_router
expect(router.state.routes, const [RoomsRoute(), RoomRoute(7)]);
```

Platform back, the predictive back gesture and the iOS swipe come from
`typed_router_test`; see [Testing](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/testing.md).

A route type without a node fails with an `ArgumentError` only when the
app navigates to it. One test over a sample of every route catches, for
the routes it lists, a missing node, a node without a name and a field
without value equality before a user does; see
[Testing](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/testing.md#every-route-has-a-node).

## Behaviour you can rely on

The operations follow `Navigator` and go_router, so screens behave the
same after the migration:

- `go` to a route of another tab switches tabs; `push` goes into the
  active tab, a route of another tab too.
- `pop` closes a dialog above the top page first, as go_router's `pop`
  does.
- `replace` updates the top page in place without a transition; observers
  hear nothing, as with go_router.
- Back on the root page of a tab closes the app, as in go_router.
- `pop` takes the page off at once, as go_router's `pop`: a dialog shown
  right after lands on the page below. A dialog shown in the same callback
  as `go` or `push` lands on the old page, as in go_router; see
  [Navigation](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/navigation.md#dialogs-after-a-navigation).

## Behaviour that differs

Where go_router silently loses something, typed_router does not; where
the models differ, the difference is named here:

- **A result of the wrong type.** go_router checks it only when `push<T>`
  is typed at the call site. Here `push` is typed by the route, so every
  `pop(result)` of a pushed route is checked (a `void` route takes any), on `router.pop` and
  `Navigator.pop` alike: an error before the page leaves, as with a
  `Route<T>`. Mismatches go_router let through show up after the
  migration; fix the route's `T` or the value popped.
- **An awaited `push` whose page leaves without a pop** (`go` elsewhere, a
  redirect, a re-check, a tab reset, `dispose`) completes with `null`. In
  go_router such a future never completes.
- **A `push` that a redirect sends elsewhere** completes with `null` at
  once. go_router hands the future to the redirect's target.
- **`router.state` is the stack on screen, pushed pages included.**
  go_router's `routerDelegate.currentConfiguration.uri` (and the address
  bar) stays on the last `go`, under every `push` since; `router.state.top`
  is the page on top, as `GoRouter.state` after a push.
- **`TypedRouterState.of(context)` is the whole router's state,** not the
  state of the page that asks, as `GoRouterState.of` is. A page that left
  reads the last state it was in while it animates out.
- **`router.state` exists before the router is shown:** the initial route,
  before redirects. The redirects check it when the router is shown.
- **Redirects do not run on `pop`.** go_router runs them again on
  `context.pop()`, for the location left after the pop. A change that
  should send the user elsewhere is a re-check (`refresh`,
  `refreshListenable`), which checks every route on the stack, pages
  pushed on top included.
- **`TypedRouter.of(context)` is equal to the router, not identical:**
  it is bound to `context`, so the route it opens reads where it was
  opened from (`RouteReferrer`). A test that checked `same(router)`
  checks `equals(router)`; `GoRouter.of` returns the router itself.
- **A navigation asked for while widgets build** (from `initState`) is
  held until the end of the frame, in debug and release alike; debug
  reports it. With go_router, Flutter's own assertion (`setState` during
  build) fails in debug, and release applies it.
