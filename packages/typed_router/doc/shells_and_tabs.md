# Shells and tabs

## `ShellNode`: a frame with its own navigator

A shell puts a frame around the routes below it and shows them in a
navigator of its own, like go_router's `ShellRoute`: a side rail, the
frame of a multi-step flow. For a list | detail that becomes a stack on
narrow windows, see [`SplitShellNode`](#splitshellnode-miller-columns).

```dart
ShellNode<NoParentRoute>(
  builder: (context, state, navigator) => ListDetailScaffold(
    list: UsersList(selected: state.find<UserRoute>()?.id),
    detail: navigator,
  ),
  children: [
    RouteNode<UsersRoute>(
      build: (context, users) => const NoSelection(),
      children: [
        RouteNode<UserRoute>(
          build: (context, user) => UserDetails(user.id),
        ).withParent((user) => const UsersRoute()),
      ],
    ),
  ],
)
```

- A shell is not a route: it has no value and is not in `state.routes`.
  It is transparent for the parent type: `ShellNode<RoomsRoute>` sits
  under a `RoomsRoute` node, and its children are put there with
  `withParent` as if the shell were not there.
- `builder` gets the router's whole state and the shell's navigator, and
  rebuilds on every navigation.
- `go` builds the shell with the chain and keeps the same shell while the
  navigation stays inside it. `push` of a child goes into the shell on
  screen, or starts a new shell when another page covers it.
- Back, the back gesture and `router.pop()` close the shell's top page
  first.

## `SplitShellNode`: Miller columns

A split shows the last pages of its stack side by side on a wide box and
as an ordinary stack on a narrow one: users | user, then user | games when
the games open. There is one stack either way,
`[UsersRoute(), UserRoute(7), UserGamesRoute(7)]`; only how it is shown
follows the width.

```dart
SplitShellNode<NoParentRoute>(
  maximumColumns: (size) => size.width ~/ 360,
  children: [
    RouteNode<UsersRoute>(
      build: (context, users) => const UsersList(),
      placeholder: (context, users) => const Text('Pick a user'),
      children: [
        RouteNode<UserRoute>(
          build: (context, user) => UserDetails(user.id),
          placeholder: (context, user) => const Text('Pick a section'),
          children: [
            RouteNode<UserGamesRoute>(
              build: (context, games) => UserGames(games.userId),
            ).withParent((games) => UserRoute(games.userId)),
          ],
        ).withParent((user) => const UsersRoute()),
      ],
    ),
  ],
)
```

- `maximumColumns` gets the split's own size, not the window's: a split
  beside a rail or inside a tab gets less. Fewer than 2 is a stack.
- The columns are the routes of the split's stack and, after the top one,
  its `placeholder`; the last `maximumColumns` are on screen, earlier pages
  stay alive off screen. A top without a placeholder takes the rest of the
  row; a single page takes it all. A nested shell is a column only on top.
- Every route's column is a page of its own, in a navigator of its own:
  its app bar back button, `PopScope` and `Navigator.pop` work as on any
  page. The first column has no back button. The back button (or `pop`) of
  any other column closes it and every column right of it, with its result
  for that column's `push`. The back gesture (predictive back, the iOS
  swipe) belongs to the deepest column; under it, the page of the column to
  its left shows that level's placeholder.
- Wide, columns change at once; narrow, pages keep their transitions. A
  change of width keeps every screen's state and focus.
- A change of width moves the pages into other navigators, and Flutter
  cannot move a route between navigators: a dialog or a sheet opened in a
  column or in the stack closes with `null`. Open the ones that must stay
  with `useRootNavigator: true` (`showDialog` does by default).
- Select with `go(UserRoute(8))`, go deeper with `push`. Back and
  `router.pop()` pop the top page in both forms.
- The placeholder is part of the frame, like anything a shell's builder
  draws: `Navigator.pop(context)` there closes the whole split.
- `onExit` and `PopScope` work as in a stack. A page over every column
  takes `parentNavigatorSlot`; no hero flies between the columns.

Without `builder`, every column but the last takes `1 / maximumColumns` of
the width and the last the rest. A builder gets typed columns and sizes
them by their routes, with an interface of the app's own on its route
classes:

```dart
abstract interface class WideColumn {}

class UserRoute extends TypedRoute<void> implements WideColumn { ... }

builder: (context, state, columns) => Row(
  children: [
    for (final column in columns)
      Expanded(
        flex: column.route is WideColumn ? 2 : 1,
        child: column.child,
      ),
  ],
),
```

A column is a `RouteColumn` (a page) or a `PlaceholderColumn` (the
placeholder of `column.route`'s level). Put each `child` in the tree
exactly once.

## `StatefulShellNode`: tabs

Tabs keep a navigator and a stack per branch, like go_router's
`StatefulShellRoute`. Branches are named by types, never by index:

```dart
abstract class RoomsBranch {}

abstract class ProfileBranch {}

StatefulShellNode(
  builder: (context, state, shell) => Scaffold(
    body: shell,
    bottomNavigationBar: NavigationBar(
      selectedIndex: shell.currentIndex,
      onDestinationSelected: (index) => index == shell.currentIndex
          ? shell.resetBranchAt(index)
          : shell.goBranchAt(index),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.forum), label: 'Rooms'),
        NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
      ],
    ),
  ),
  branches: [
    BranchNode<RoomsBranch>(
      initial: const RoomsRoute(),
      children: [roomsNode],
    ),
    BranchNode<ProfileBranch>(
      initial: const ProfileRoute(),
      children: [profileNode],
    ),
  ],
)
```

- A branch is built on its first visit and keeps its stack while another
  one is shown.
- `go` to a route of another branch switches to that branch. `push` goes
  into the active branch, a route of another branch too, as go_router's
  `push`.
- `StatefulShell` is what the builder frames: the active branch's
  navigator, plus
  - `goBranch<B>()` / `goBranchAt(index)`: show a branch with its kept
    stack;
  - `resetBranch<B>()` / `resetBranchAt(index)`: show a branch from its
    initial route (go_router's `goBranch(index, initialLocation: true)`);
  - `currentIndex`, `activeBranch`, `branches`: for index-based widgets.
- Switching is a navigation: redirects run, listeners hear about it.
- Tabs inside a branch of other tabs not on screen come first: their
  `goBranch` or `resetBranch` switches the outer tabs to the branch that
  holds them, keeping every stack, as go_router's `goBranch`. A
  `StatefulShell` kept from before the tabs were built anew acts on the
  current ones; with the tabs nowhere on the stack, it goes to the
  branch's initial route.
- Nodes inside a branch start their own chains (`NoParentRoute`), so a
  branch's routes fit anywhere in the tree.

### Back on the first page of a tab

As in go_router, back on the root page of any branch closes the app. To go
to the first tab instead, frame the shell in a `PopScope`:

```dart
builder: (context, state, shell) => PopScope(
  canPop: shell.currentIndex == 0,
  onPopInvokedWithResult: (didPop, result) {
    if (!didPop) shell.goBranchAt(0);
  },
  child: Scaffold(body: shell, bottomNavigationBar: ...),
),
```

### A custom branch container

To lay the branches out yourself (a cross-fade, a `PageView`), as with
go_router's `navigatorContainerBuilder`, put `shell.navigators` in your
container instead of `shell`:

```dart
builder: (context, state, shell) => PageView(
  controller: pages, // moved to shell.currentIndex when it changes
  onPageChanged: shell.goBranchAt,
  children: shell.navigators,
),
```

- The container only lays the navigators out. Switching is still
  `goBranch` / `goBranchAt`, and back goes to the branch at
  `currentIndex` whatever the container shows.
- Put each navigator in the tree exactly once, and keep the hidden ones
  in the tree, or their screens lose their state.
- Hiding is the container's job: `TickerMode`, focus, hit testing,
  semantics. `StatefulShell` itself uses an `IndexedStack` with
  `TickerMode` off for hidden branches.
- A `PageView` must also keep `onPageChanged` from switching to the
  branches an `animateToPage` passes on its way. The example app's "Tabs
  in a PageView" scenario has a complete version.

## Navigator slots

By default a route shows in the nearest shell's or branch's navigator. A
`NavigatorSlot` names a navigator, so a route can show in another one, as
go_router's `parentNavigatorKey`:

```dart
final roomsSlot = NavigatorSlot();

BranchNode<RoomsBranch>(
  navigatorSlot: roomsSlot,
  initial: const RoomsRoute(),
  children: [
    RouteNode<RoomsRoute>(
      build: (context, rooms) => const RoomsScreen(),
      children: [
        // Above the tabs, with no tab bar under it.
        RouteNode<CreateRoomRoute>(
          parentNavigatorSlot: NavigatorSlot.root,
          build: (context, create) => const CreateRoomScreen(),
        ).withParent((create) => const RoomsRoute()),
      ],
    ),
  ],
)
```

- `NavigatorSlot.root` is the router's root navigator; any other slot
  names the navigator of a `ShellNode` or `BranchNode` above the route.
- A slot is not a `GlobalKey`: every instance of a shell on the stack has
  its own navigator, and several routers can use the same tree. Slots
  compare by identity.
- Children without their own slot stay in their parent's navigator.
- `router.navigatorOf(slot)` gives the slot's navigator on screen, for
  code outside the shell that shows a dialog in it.

## Heroes and observers

- Every shell and branch navigator gets its own `HeroController` with the
  app's flight path (an arc in `MaterialApp`), as go_router does. A hero
  flies inside one navigator; heroes between navigators do not fly, as
  in Flutter.
- The router's `observers` hear the events of every shell and branch
  navigator too. See [Observers](https://github.com/4akloon/typed_router/blob/main/packages/typed_router/doc/observers.md).
