# Changelog

## 0.11.0 - 2026-12-12

- `SplitShellNode`: one stack shown as Miller columns on a wide box and as
  an ordinary stack on a narrow one: users | user, then user | games when
  the games open. `maximumColumns(size)` gets the split's own size. Every
  route's column is a page in a navigator of its own, so its app bar back
  button, `PopScope` and `Navigator.pop` work natively; the back button of
  a column closes it and every column right of it; the back gesture belongs
  to the deepest column. Screens keep their state across a change of
  width; a dialog or sheet opened in a column or in the stack closes with
  `null` then (open it with `useRootNavigator: true` to keep it). The guide
  "Shells and tabs" describes it.
- `RouteNode.placeholder`: what a split shows next to a route while it is
  on top.
- A builder of a split gets typed columns (`SplitColumn`: `RouteColumn`,
  `PlaceholderColumn`) and sizes them by their routes, e.g. with a marker
  interface of the app's own.
- The README and the API docs no longer mark the package as experimental.
- **Fixed:** `router.pop(result)` of the only page of a shell or a tab
  (which takes the shell's or tabs' page off with it) completes the push
  awaiting the page with `result`, as go_router's `pop`; it completed with
  `null`.
- **Fixed:** a shell or tabs page that leaves (`go`, a redirect, `pop`)
  animates out showing its top page, as with go_router; the pages above
  the first one of its navigator vanished at the start of the transition.
- **Behaviour change:** when a shell's or a tab's navigator leaves with
  it, the root's `NavigatorObserver`s no longer hear `didRemove` for its
  pages: they go with the navigator, as natively and with go_router. Its
  dialogs and other routes without a page are still closed (their
  `Future`s complete with `null`) and heard as `didRemove`, wherever they
  stand, under a page too. **Migration:** an observer that counted those
  removals can count the shell's or tabs' page leaving the root navigator.
- **Added:** `RouteAnchor<T>` marks a place in the UI with a value of the
  app's own; a route opened from below it reads the value with
  `RouteReferrer.maybeOf<T>(context)`: where it was opened from, for one
  step. `go`, `push`, `replace`, `pushReplacement` and
  `pushAndRemoveUntil` of `TypedRouter.of(context)` carry it to the page
  they open; `showDialog`, `showModalBottomSheet` and `showMenu` carry it
  as they carry the theme. `TypedRouter.anchoredAt(value)` gives the value
  where there is no context (a link, a notification). See "Where a route
  was opened from" in the navigation guide, and the README's recipe for a
  route of the app's own.
- **Breaking:** `TypedRouter.of(context)` returns the router bound to
  `context`: equal to the router (`==`, `hashCode`), not identical. An
  app's own router in a `TypedRouterScope` still comes back as it is.
  **Migration:** a test that checks `same(router)` checks `equals(router)`;
  code that compares routers with `identical` compares them with `==`.
- **Behaviour change:** `Navigator.pop(context)` on the only page of a
  navigator, which would leave it empty, is reported as an error in debug
  (through `FlutterError.reportError`, and to `TypedRouterObserver.didWarn` as
  the new `LastPagePopWarning`), as `Navigator` and go_router fail an assertion
  there. The page still stays, made anew; it keeps its referrer
  (`RouteReferrer`), and the push awaiting it keeps waiting instead of
  completing with the popped result. The kept stacks of tabs not on screen are
  still lost when such a tabs page is popped. A `Navigator.pushReplacement` of
  that page with a route without a page is the same error, reported as a
  replacement: the page stays and the new route is closed, its push completing
  with `null`. **Migration:** use `Navigator.maybePop`, or check
  `Navigator.canPop` before popping; push a route over the page instead of
  replacing it.
- **Breaking:** `RouterWarning` is sealed and has a new subtype,
  `LastPagePopWarning`. **Migration:** an exhaustive `switch` over a
  warning adds a case for it, or a wildcard.
- **Breaking:** `TypedRouter` has a new member, `anchoredAt`. **Migration:**
  a class of the app's own that `implements TypedRouter` without `Fake`
  implements it (returning itself, or a view that carries the value).
- **Fixed:** `router.popUntil` closes the dialogs and other routes without a
  page above the page it keeps, in its navigator and the router's navigators
  around it, as `Navigator.popUntil` does; observers hear them popped. Before, a
  dialog above a page that stayed was left open. When `onExit` refuses, nothing
  closes; a dialog the app shows right after `popUntil` stays.
- **Fixed:** a page that animates out reads the last state it was in through
  `TypedRouterState.of`, so its screen no longer rebuilds for a stack
  without it.
- **Fixed:** navigating from inside `onExit` or a redirect fails in release
  builds too, with a `FlutterError` reported as the hook's failure; before, only
  debug caught it, and release could ask the same hook again without end.
- **Behaviour change:** a change that only gives the pages equal routes
  anew (`go` to an equal route) no longer reaches
  `TypedRouterObserver.didNavigate`; the router's listeners still hear it.
  `pushReplacement` with an equal route is still reported. **Migration:**
  none, unless an observer counted such calls.
- **Behaviour change:** one check runs each redirect once for each route
  value: a parent that several pages on the stack share is asked once, and
  a shell's or tabs' redirect once, however many pages stand in it.
  **Migration:** none; a redirect with a side effect (a log) now runs it
  once.

## 0.10.0 - 2026-12-01

- **Breaking:** `PageFactory.createPage<T>` builds a `Page<T>` for the
  result type of the route: a route opened by `push` (and `replace`,
  `pushReplacement`, `pushAndRemoveUntil`) gets its own type, so its page's
  route refuses a popped result of another type, as after
  `Navigator.push<T>`; a route opened by `go` or a redirect, and a shell's or
  tabs' page, get `Object?`. `replace` updates a typed page in place only
  for a route of the same result type (another type gets a new page); a
  page of `Object?` it updates stays one. **Migration:** in your factory,
  write `Page<T> createPage<T>(PageRequest request) => MaterialPage<T>(...)`
  (the README's recipes show it); give a page and route class of your own
  a type parameter too (`FadePage<T> extends Page<T>`, a `PageRoute<T>`).
  The compiler lists every factory.
- **Behaviour change:** a result of another type than the route's is
  refused before the page leaves, on `Navigator.pop(context, result)` as
  on `router.pop(result)`, as `Navigator` and go_router do: the page stays
  and its push keeps waiting. Before, `Navigator.pop` closed the page and
  completed the push with `null`. A page of `Object?` that `replace`
  updated in place takes any value on `Navigator.pop`, as before.
  **Migration:** pop with a value of the route's type, or declare the route
  `TypedRoute<Object?>`.
- **Behaviour change:** `router.pop()` of a page on screen takes it off its
  navigator at once, as `Navigator.pop` and go_router's `pop` do:
  `Navigator.canPop`, `ModalRoute.isCurrent` and observers see the page
  below right away, and a dialog shown right after lands on it. Other
  operations are still shown in the next frame. **Migration:** drop a
  post-frame wait after `pop` that only waited for the page to leave.
- **Behaviour change:** `go`, a redirect or a re-check that reaches an
  equal route already on the stack keeps its page and `State` and gives it
  the new value, with the callbacks outside `fields`, as go_router's `go`
  to the same location gives the page the new `extra`; parents built by
  `withParent` too. `go` with the same values (`identical`) changes
  nothing. Such an update does not ask `onExit`. **Migration:** none,
  unless a screen relied on keeping the value it was opened with.
- **Behaviour change:** a navigation asked for while widgets build (from
  `initState`, a `LayoutBuilder`, an observer's callback) applies after
  the frame, in debug and release alike; debug reports it through
  `FlutterError.reportError`. `router.state` changes after the frame, and
  what the operation throws comes then too (a `push`'s future fails with
  it). A router not shown yet navigates at once. Before, debug failed an
  assertion and lost it, release applied it. **Migration:** navigate from a callback, or
  schedule it with `addPostFrameCallback`, to silence the report.
- **Behaviour change:** `goBranch`, `goBranchAt`, `resetBranch` and
  `resetBranchAt` of tabs inside a branch of other tabs not on screen
  show them, as go_router's `goBranch`: the outer tabs switch to the branch
  that holds them, keeping every branch's stack. A `StatefulShell` kept from
  before the tabs were built anew acts on the current tabs; with the tabs
  nowhere on the stack, it goes to the branch's initial route. Before, the
  call did nothing. **Migration:** none.
- **Behaviour change:** `replace` and `pushReplacement` of the only entry
  end as with entries below: `replace` keeps the page and its `State` and
  shows the new value; `pushReplacement` makes a new page with it. Before,
  both showed the old route object, and `replace` made a new page.
  **Migration:** none.
- **Behaviour change:** a node's redirect that returns its own route (or
  an equal copy, or the target's top route) lets it through at any depth
  of the stack, as `null` does; before, below the top it sent the stack to that route and dropped
  everything above it. **Migration:** none.
- `go` into a kept branch of tabs that sit inside a kept branch of other
  tabs keeps that branch's pages and their `State`, and every stack on the
  way, as a kept branch on screen does; before, its screens were built
  anew.
- `replace` of a shell's only page keeps the shell, its navigator and its
  `State`, as go_router's `replace`; before, it built a new shell.
- `TypedRouterObserver`, the router's counterpart of `NavigatorObserver`,
  passed as `TypedRouter(routerObservers:)`: `didNavigate` hears every
  change of `router.state` with `previous`, `next` and a `NavigationKind`
  (the operation, `back` for a page closed past the router, tab switches,
  re-checks), before the router's listeners; `didFail` hears a failed
  navigation (`RedirectFailure`, `ExitFailure`), which still goes to
  `FlutterError.reportError` too; `didWarn`, in debug builds only, hears a
  navigation asked for while widgets build, a `RouteNode` without a name
  and a field without value equality. The library prints nothing; the
  "Observers and analytics" guide has a logging observer to copy.
- `TypedRouter(navigatorKey:)`, as `GoRouter(navigatorKey:)`: the root
  navigator takes the app's own `GlobalKey`, so code outside the widget
  tree that reads `navigatorKey.currentContext` (services, dialogs, other
  packages) keeps working after a migration.
- `TypedRouter.nameOf(route)`: the `name` of the node that shows a route,
  the same `RouteSettings.name` observers see, for code that listens to the
  router (analytics, session replay).
- **Behaviour change:** a page factory that drops `request.name` fails an
  assertion in debug instead of throwing a `StateError` in every build; a
  release build shows the page. A dropped `request.key` still throws.
  **Migration:** none.
- The migration guide names the behaviour that differs from go_router and
  maps `navigatorKey` and the node's name; the testing guide has a test
  that checks every route for a named node and value equality.
- `RedirectChainError` for a chain of copies of one route says that a
  redirect returns a new copy, and to return `null` instead.
- The guides describe equality and kept values ("Routes and the tree"), when
  redirects run compared with go_router ("Redirects"), and `pop` with
  dialogs ("Navigation").

## 0.9.0 - 2026-11-24

- `RouteNode.onExit`, as go_router's `GoRoute.onExit`: asks before a page
  leaves the stack on screen, on every operation that removes it (`go`,
  `replace`, `pushReplacement`, `pop`, `popUntil`, `pushAndRemoveUntil`, a
  tab reset) and on back (the back button, predictive back,
  `Navigator.maybePop`). A page with `onExit` does not take the back
  gesture, as with `PopScope(canPop: false)`; its own `PopScope` decides
  first. A re-check of the stack, a page in a branch not on screen,
  `Navigator.pop(context)` and `dispose` do not ask. An `onExit` that
  returns a `Future` makes the operation wait; a newer navigation
  meanwhile wins. The guide "Back and gestures" describes it, and the
  migration guide maps go_router's.

## 0.8.0 - 2026-11-23

- The packages are named `typed_router` and `typed_router_test`, after
  go_router (`TypedRouter` ↔ `GoRouter`, `TypedRouterState` ↔
  `GoRouterState`). The versions before 0.8.0 were developed as
  `typed_navigator` and never published; this is the first release.

- Documentation: guides for every part of the router (getting started,
  routes and the tree, navigation, redirects, shells and tabs, back and
  gestures, page factories, observers, testing), recipes, and a migration
  guide from go_router. A dialog or `Navigator.pop` right after an
  operation reaches the old page; the recipe is in the navigation guide.

- **Breaking:** `NavigationState` is renamed `TypedRouterState`, after
  go_router's `GoRouterState`, as `TypedRouter` follows `GoRouter`.
  **Migration:** rename the type; `TypedRouterState.of(context)` replaces
  `NavigationState.of(context)`, and `router.state` is a
  `TypedRouterState`.

- Operations as in `Navigator` and go_router:
  - **Breaking:** `replace` now updates the top page in place (same page,
    no transition, the screen keeps its state; navigator observers hear
    nothing), as go_router's. The former `replace` is `pushReplacement`.
    With nothing below the top entry, both go to the route as `go` does.
    **Migration:** where a new page with a transition is wanted, call
    `pushReplacement`.
  - **Breaking:** `pop` closes what is above the top page first — a dialog
    (a route without a page) or a drawer (local history) — as
    `Navigator.pop` and go_router's; `canPop` counts them. Before, the page
    went with the dialog.
  - **Breaking:** `push` of a route of another tab of the tabs on screen
    goes into the active tab, as go_router's, instead of opening the tabs
    again.
  - `pushAndRemoveUntil` whose predicate keeps nothing leaves the route
    alone, as `Navigator.pushAndRemoveUntil`, instead of throwing.
  - `TypedRouter.navigatorOf(slot)` gives the navigator of a shell's or
    branch's slot, for code outside the shell's widgets.
  - `TypedRouterScope` is public: put a router (a fake one in a widget
    test) above widgets for `TypedRouter.of` and `TypedRouterState.of`.
  - A predictive back gesture over a shell or tabs closes a drawer (a
    local history entry) opened inside first.

- Fixes:
  - A native `Navigator.pop` of the only page of a navigator no longer
    leaves it empty: the page comes back made anew (its screen state
    reset), as the state says; listeners hear one change.
  - A native pop of a shell's page in a hidden tab leaves its kept stack.
  - Tabs on their roots tell Android the app does not handle back; a
    hidden branch no longer counts.
  - An operation on the error screen checks the whole stack it leads to;
    only one the redirects let through leaves the error screen.
  - `TypedRouter.of(context)` works inside a redirect.
  - A native pop after `dispose` no longer throws.
  - An error of an app's `PopScope` inside a pushed shell is no longer
    swallowed.
  - When a shell's or tab's navigator leaves, observers hear `didRemove`
    for its routes, not `didPop`.
  - The root navigator of a `WidgetsApp` flies heroes (straight), as
    go_router's does.
- **Breaking (build-time checks):** a `RouteNode` without a route type, a
  `BranchNode` without a branch type, a branch whose `initial` is shown
  outside its navigator, and a `withParent` that returns `Never` now fail
  with `ArgumentError` when the router is built. **Migration:** add the
  type argument, or show the initial route inside its branch.

- Public classes are open: `TypedRouter`, `TypedRouterState`, the tree
  nodes, `PageRequest`, `NavigatorSlot`, `RedirectChainError` and
  `StatefulShell` are no longer `final`, as go_router's classes are not.
  An app can fake the router for code it passes the router to
  (`implements TypedRouter`), declare nodes as classes
  (`extends RouteNode<RoomRoute>`, passing everything to the super
  constructor) and fake a state for its own code. `PageRequest`'s
  constructor is public, to test an app's own page factory.

- **Breaking:** the repository is a pub workspace; the library depends on
  `flutter` and `meta` only and needs Flutter 3.44 or later.
  **Migration:**
  - `package:typed_router/material.dart` and `cupertino.dart` are gone:
    copy the `MaterialPageFactory` / `CupertinoPageFactory` recipe from the
    README into the app, on `material_ui` / `cupertino_ui` (Flutter 3.50
    deprecates `flutter/material.dart` and `cupertino.dart`) or on your
    design system.
  - `package:typed_router/testing.dart` is gone: add
    `typed_router_test` to `dev_dependencies` and import
    `package:typed_router_test/typed_router_test.dart` for
    `systemBack`, `predictiveBack`, `startPredictiveBack`, `iosEdgeSwipe`
    and `PlatformNavigationLog`. `flutter_test` no longer comes with the
    library.
  - `stateAfterGo` / `stateAfterPush` are methods of `TypedRouter`
    (`@visibleForTesting`), not an extension: drop the `testing.dart`
    import, the calls stay the same.

## 0.7.1 - 2026-11-20

- `TypedRouter(observers:)`: `NavigatorObserver`s of the root navigator
  that also hear the navigators of shells and tabs branches, as go_router's
  do. `RouteNode.name` (optional, not unique) names the node's pages
  (`Page.name`, so `RouteSettings.name` for Sentry and analytics) and the
  node in the router's errors. For typed events, listen to the router and
  read `state`.
- **Breaking:** `PageRequest` gained `name`. **Migration:** a page factory
  of your own must pass `name: request.name` to its page, as it passes
  `key`, or the router throws `StateError` (a factory that sets a name of
  its own, too).

## 0.4.3 - 2026-11-20

- Heroes fly inside a shell's navigator and inside every tabs branch:
  each nested navigator has a hero controller of its own, along the app's
  flight path (an arc in `MaterialApp`), as go_router does. Heroes do not
  fly between navigators.
- **Note:** a shell builder that wrapped `navigator` in its own
  `HeroControllerScope` is now shadowed by the nested controller (drop the
  wrapper); `HeroControllerScope.none` above the router no longer stops
  flights inside nested navigators, as in go_router.

## 0.3.10 - 2026-11-20

- `NavigationState.of(context)` reads the router's state and rebuilds the
  screen on every navigation, as `GoRouterState.of`.
- `NavigationState.routeAfter(route)` answers the route right above
  `route`'s entry nearest to the top: the item a list opened, which the
  list highlights while a back gesture reveals it.
- Fix: a predictive back gesture over a shell or tabs pushed above another
  page closed the whole level; it now closes the page on top inside it,
  or nothing when that page refuses with `PopScope`, as
  `NavigatorPopHandler` does. A level nested under another page no longer
  takes the gesture with it. A `maybePop` from a level's frame goes to the
  navigators inside, the deepest first.
- Fix: `resetBranch` / `resetBranchAt` rebuilt the branch's initial
  screens, so tapping the active tab again reset a tab already on its
  first page. Like go_router's `goBranch(index, initialLocation: true)`,
  the screens the initial chain shares with the branch's stack now stay,
  and nested tabs keep their stacks.

## 0.3.9 - 2026-11-19

- `StatefulShell.navigators`: the branch navigators in tab order, each
  kept alive, for a tabs builder that lays them out in its own container
  (a cross-fade, a `PageView`), like go_router's `navigatorContainerBuilder`.
  Switching stays `goBranch`; bind a scrolling container to the shell both
  ways.

## 0.3.8 - 2026-11-19

- Tabs not on screen stop ticking (`TickerMode`), and every nested
  navigator is a semantics boundary, as go_router renders them:
  `pumpAndSettle` settles with an animation in a hidden tab, and a shell's
  frame stays visible to screen readers.

## 0.3.6 - 2026-11-19

- `tester.startPredictiveBack()` in `typed_router/testing.dart`
  (experimental) returns a `PredictiveBackGesture` to drive the gesture
  step by step (`moveTo`, `commit`, `cancel`) and check the screen
  mid-gesture. `predictiveBack()` is built on it and now sends the touch
  position as Android does.

## 0.3.5 - 2026-11-19

- A pageless route in the navigator of a shell or a branch that leaves the
  state now completes with `null` instead of hanging forever; Flutter and
  go_router dispose such a navigator with the route.
- `StatefulShellNode` documents back on a tab root: close the app (as
  go_router), or frame the shell in a `PopScope` to go to the first tab.

## 0.3.4 - 2026-11-19

- An Android predictive back gesture now closes only the page on screen.
  With shells and tabs it used to close the top page of every navigator,
  including covered shells and hidden branches (flutter/flutter#152323,
  which go_router shares). The router's pages say they cannot pop while
  their navigator is off screen; a dialog over a shell takes the gesture
  itself. Page factories need no change.

## 0.3.3 - 2026-11-19

- Navigator slots, like go_router's `parentNavigatorKey`:
  `NavigatorSlot.root` or a `NavigatorSlot` given to a `ShellNode` or
  `BranchNode` (`navigatorSlot`), chosen by `RouteNode(parentNavigatorSlot:)`
  to show a route above the tabs or in an outer shell; its children follow
  it. Shell and tab redirects still guard such routes. A foreign slot, a
  slot deeper than the parent's navigator or a slot on two nodes fails
  when the router is built.

## 0.3.2 - 2026-11-19

- Tabs, like go_router's `StatefulShellRoute`: `StatefulShellNode` with
  `BranchNode<B>` branches named by types, each with its own navigator and
  kept stack; lazy branches; the builder frames a `StatefulShell` with
  `currentIndex`, `activeBranch`, `goBranch<B>()`, `goBranchAt`,
  `resetBranch<B>()`, `resetBranchAt`. `go` to a route of another branch
  switches to it and keeps what it can; `push` stays in the active branch.
  Malformed tabs fail when the router is built.

## 0.3.1 - 2026-11-19

- `ShellNode`, like go_router's `ShellRoute`: a frame with its own
  navigator around the routes below it; `builder(context, state,
  navigator)`, optional `pageFactory` and `redirect`. `go` keeps the shell
  while the navigation stays in it; `push` goes into the shell on screen or
  starts a new one; the back button pops the deepest current navigator
  first. `NavigationState.toString` marks shell navigators with brackets.
- A `PageFactory`'s route must show the child of its current page, as
  `MaterialPage` does: the router updates a shell's page in place.

## 0.2.2 - 2026-11-19

- `TypedRouterTargets` in `typed_router/testing.dart` (experimental):
  `router.stateAfterGo(route)` and `router.stateAfterPush(route)` build the
  target a redirect receives, to call a redirect on its own in a test, as
  go_router tests build a `GoRouterState`.

## 0.2.1 - 2026-11-19

- Redirects, as in go_router. `TypedRouter(redirect:)` and
  `RouteNode(redirect:)` return the route to go to instead, or `null`; they
  get the `Router`'s `BuildContext` (a dependency on an inherited widget
  re-runs them) and run while the router is shown, including before its
  first frame. A redirect replaces the operation's target (`go`, `push`,
  `replace`, `pushAndRemoveUntil`); the push of a redirected route
  completes with `null`. `refreshListenable` and `refresh()` re-check the
  whole stack. `redirectLimit` (5) and loops end in `RedirectChainError`.
  When the redirects fail as the router is shown or re-checks the stack,
  `errorBuilder` (or a plain built-in screen) is shown and
  `NavigationState.error` holds the error.

## 0.1.9 - 2026-11-19

- `typed_router/testing.dart` (experimental): platform back for widget
  tests. `tester.systemBack()`, `tester.predictiveBack()` and
  `tester.iosEdgeSwipe()` send what the platform sends and settle;
  `PlatformNavigationLog` records `SystemNavigator.pop` and
  `setFrameworkHandlesBack`. `flutter_test` is now a dependency for this
  entry point; the core and the adapters do not import it.

## 0.1.8 - 2026-11-19

- The Android back button goes through the router as through the native
  navigator: a dialog above the top page closes first, `PopScope` can
  block, then the top page leaves (state and its push follow); on the
  first page the platform closes the app. Routes opened imperatively
  behave natively around router operations: `push` keeps them under the
  new page, removing their page removes them.

## 0.1.7 - 2026-11-19

- Stack operations on `TypedRouter`: `go` (the route's chain from the
  tree, keeping entries of the common prefix), `push` (typed
  `Future<T?>`), `pop`, `canPop`, `popUntil`, `replace`,
  `pushAndRemoveUntil`. Every push completes exactly once: with the result
  of `pop` or of a native `Navigator.pop(context, result)`, or `null` when
  its entry leaves any other way; predicates are atomic.
- A router navigates without a widgets binding, e.g. in `main` before
  `runApp`.

## 0.1.6 - 2026-11-19

- `TypedRouter` is a `RouterConfig`: pass it to
  `MaterialApp.router(routerConfig: router)` or `WidgetsApp.router`. It
  shows the state in a root navigator, removes pages the navigator pops by
  itself (app bar back, iOS swipe, predictive back) from the state, and
  offers `navigator` for code outside the widget tree and
  `TypedRouter.of(context)`.
- `PageFactory` and `PageRequest`: the router's factory turns screens into
  pages, a `RouteNode` may have its own; a page without the request key is
  a `StateError`. `MaterialPageFactory` (`typed_router/material.dart`)
  and `CupertinoPageFactory` (`typed_router/cupertino.dart`) are ready
  to use; the core imports neither.
- **Breaking:** `TypedRouter` requires `pageFactory`. **Migration:** add
  `pageFactory: const MaterialPageFactory()` (or your own factory).

## 0.1.5 - 2026-11-19

- `TypedRouter`: the application's router, created from the route tree and
  an initial route (its ancestors built from the tree), with `state`, the
  `Listenable` contract and `dispose`; no widgets binding needed, no global
  access, several independent routers per process.

## 0.1.4 - 2026-11-19

- Navigation transaction (internal): a candidate state runs through
  synchronous steps and is committed before the call returns; listeners
  are notified only when the state changed, a failing step is reported
  and leaves the state unchanged, entries that leave the state are
  reported by identity, and navigating from a step or during build fails
  in debug.

## 0.1.3 - 2026-11-19

- `NavigationState`: an immutable, never-empty snapshot of the active path
  with `routes`, `top`, `find<R>()` and `contains<T>()`; equal when it holds
  the same pages.

## 0.1.2 - 2026-11-19

- Route tree: `RouteNode<R>` with `build`, `children` and `withParent`,
  `TreeNode<P>` and the `NoParentRoute` marker; a child's parent route is
  checked by the compiler.

## 0.1.1 - 2026-11-19

- `TypedRoute<T>`: a route as a value, with equality from `fields` and
  the result type `T`.
