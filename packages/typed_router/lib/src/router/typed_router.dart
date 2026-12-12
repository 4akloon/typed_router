import 'package:flutter/widgets.dart';
import 'package:typed_router/src/anchor/anchored_navigation.dart';
import 'package:typed_router/src/anchor/anchored_navigation_scope.dart';
import 'package:typed_router/src/anchor/anchored_router.dart';
import 'package:typed_router/src/anchor/captured_anchors.dart';
import 'package:typed_router/src/anchor/route_anchor.dart';
import 'package:typed_router/src/exit/confirmed_navigation.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/observer/typed_router_observer.dart';
import 'package:typed_router/src/operation/stack_operations.dart';
import 'package:typed_router/src/page/navigator_observers.dart';
import 'package:typed_router/src/page/navigator_pages.dart';
import 'package:typed_router/src/page/page_factory.dart';
import 'package:typed_router/src/redirect/router_mount.dart';
import 'package:typed_router/src/redirect/stack_recheck.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/router/only_page_pop.dart';
import 'package:typed_router/src/router/page_pop.dart';
import 'package:typed_router/src/router/root_navigator.dart';
import 'package:typed_router/src/router/router_parts.dart';
import 'package:typed_router/src/router/slot_navigators.dart';
import 'package:typed_router/src/router/top_route_pop.dart';
import 'package:typed_router/src/router/typed_router_delegate.dart';
import 'package:typed_router/src/router/typed_router_scope.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/build_phase_navigation.dart';
import 'package:typed_router/src/transaction/navigation_controller.dart';
import 'package:typed_router/src/tree/navigator_slot.dart';
import 'package:typed_router/src/tree/no_parent_route.dart';
import 'package:typed_router/src/tree/route_tree.dart';
import 'package:typed_router/src/tree/tree_node.dart';

/// The application's router: owns the route tree and the current
/// [TypedRouterState], shows it in the root navigator and notifies
/// listeners when it changes.
///
/// Create it once, before `runApp`, keep it where the app keeps its
/// dependencies (a top-level `final`, a DI container) and pass it to
/// `MaterialApp.router(routerConfig: router)`. The library has no global
/// access to routers; several independent routers can live in one process.
/// The creator calls [dispose]; widgets never dispose it.
///
/// ```dart
/// final router = TypedRouter(
///   routes: [
///     RouteNode<RoomsRoute>(
///       build: (context, route) => const RoomsScreen(),
///       children: [
///         RouteNode<RoomRoute>(
///           build: (context, route) => RoomScreen(id: route.id),
///         ).withParent((room) => const RoomsRoute()),
///       ],
///     ),
///   ],
///   initialRoute: const RoomsRoute(),
///   // The app's own factory: see PageFactory.
///   pageFactory: const MaterialPageFactory(),
///   redirect: (context, target) => session.isBanned ? const BannedRoute() : null,
///   refreshListenable: session,
/// );
/// ```
///
/// Operations change [state] at once. [pop] takes the page off its navigator
/// at once too, as `Navigator.pop` does; the others are shown in the next
/// frame, as a declarative `Navigator` shows them. Unlike `Navigator.push`, a
/// dialog shown or a `Navigator.pop` called in the same callback as [push],
/// [go] and the like reaches the old page (go_router has the same,
/// flutter/flutter#146578). Take the navigator first and wait for the frame:
///
/// ```dart
/// final navigator = Navigator.of(context);
/// router.push(const RoomRoute(RoomId(7)));
/// WidgetsBinding.instance.addPostFrameCallback(
///   (_) => showDialog(context: navigator.context, builder: buildWelcome),
/// );
/// ```
///
/// An operation asked for while widgets build (from `initState`, a
/// `LayoutBuilder`, an observer's callback) is held until the frame ends, in
/// debug and release alike, and debug reports it: [state] changes then, and
/// what the operation throws comes after the frame too (a [push]'s future
/// fails with it). A router not shown yet has nothing building and
/// navigates at once.
///
/// {@category getting-started}
/// {@category navigation}
/// {@category back-and-gestures}
/// {@category observers}
class TypedRouter implements RouterConfig<Object>, Listenable {
  /// Creates a router over the tree of [routes] that starts at
  /// [initialRoute], with the routes above it built from the tree.
  /// [pageFactory] turns every screen into a [Page] unless the route's node
  /// has its own factory.
  ///
  /// Redirects, as in go_router: [redirect] runs first for every navigation
  /// the router checks, then the `redirect`s of the nodes (see
  /// [RouteNode.redirect]); each returns the route to go to instead, or
  /// `null` to let the navigation through. They get the context of the
  /// `Router` showing this router and run only while it is shown: a
  /// navigation before `runApp` is checked when the router is first shown.
  /// [refreshListenable] and [refresh] re-check the whole stack. A chain of
  /// more than [redirectLimit] redirects, or a loop, is a
  /// [RedirectChainError]. When the redirects fail while the router is
  /// shown for the first time or re-checks the stack, the navigator shows
  /// [errorBuilder]'s screen (a plain one without it) and [state] carries
  /// the error.
  ///
  /// [observers] observe the root navigator and, as go_router's do, the
  /// navigators of shells and tabs branches too (Sentry, analytics); for
  /// every event their `navigator` is the root one. Pages carry their
  /// node's `RouteNode.name`. For typed events, listen to the router itself
  /// and read [state].
  ///
  /// [navigatorKey] keys the root `Navigator`, as `GoRouter.navigatorKey`:
  /// give one when code outside the widget tree reads
  /// `navigatorKey.currentContext` (services, dialogs, other packages). One
  /// key belongs to one router shown at a time. Without it the router makes
  /// its own; [navigator] gives the navigator either way.
  ///
  /// [routerObservers] hear the router itself: every change of [state]
  /// with its [NavigationKind], every failed navigation, and in debug
  /// builds warnings about the tree and the routes (see
  /// [TypedRouterObserver]).
  ///
  /// Needs no widgets binding. Throws [ArgumentError] when [routes] is
  /// empty, a route type has two nodes, [initialRoute]'s type has no node,
  /// or [redirectLimit] is negative.
  factory TypedRouter({
    required List<TreeNode<NoParentRoute>> routes,
    required TypedRoute<Object?> initialRoute,
    required PageFactory pageFactory,
    TypedRoute<Object?>? Function(
      BuildContext context,
      TypedRouterState target,
    )?
    redirect,
    Listenable? refreshListenable,
    int redirectLimit = 5,
    Widget Function(BuildContext context, Object error)? errorBuilder,
    List<NavigatorObserver> observers = const [],
    GlobalKey<NavigatorState>? navigatorKey,
    List<TypedRouterObserver> routerObservers = const [],
  }) => TypedRouter._(
    RouterParts(
      routes: routes,
      initialRoute: initialRoute,
      pageFactory: pageFactory,
      redirect: redirect,
      redirectLimit: redirectLimit,
      errorBuilder: errorBuilder,
      observers: observers,
      navigatorKey: navigatorKey,
      routerObservers: routerObservers,
    ),
    refreshListenable,
  );

  TypedRouter._(RouterParts parts, this._refreshListenable)
    : _controller = parts.controller,
      _operations = parts.operations,
      _recheck = parts.recheck,
      _pages = parts.pages,
      _mount = parts.mount,
      _observers = parts.observers,
      _rootNavigator = parts.rootNavigator,
      _tree = parts.tree,
      _confirmed = parts.confirmed,
      _buildPhase = parts.buildPhase,
      _anchored = parts.anchored,
      _onlyPagePop = parts.onlyPagePop {
    _refreshListenable?.addListener(refresh);
  }

  final NavigationController _controller;
  final StackOperations _operations;
  final StackRecheck _recheck;
  final NavigatorPages _pages;
  final NavigatorObservers _observers;
  final RouterMount _mount;
  final Listenable? _refreshListenable;
  final RootNavigator _rootNavigator;
  final RouteTree _tree;
  final ConfirmedNavigation _confirmed;
  final AnchoredNavigation _anchored;
  final OnlyPagePop _onlyPagePop;
  final BuildPhaseNavigation _buildPhase;
  final BackButtonDispatcher _backButtonDispatcher = RootBackButtonDispatcher();
  final SlotNavigators _slotNavigators = const SlotNavigators();
  late final TopRoutePop _topRoutePop = TopRoutePop(
    () => _delegate.navigator,
    _operations,
    () => _controller.state,
    PagePop(() => _delegate.navigator, _controller),
  );
  late final TypedRouterDelegate _delegate = TypedRouterDelegate(
    router: this,
    controller: _controller,
    pages: _pages,
    mount: _mount,
    recheck: _recheck,
    observers: _observers.root,
    rootNavigator: _rootNavigator,
    anchored: _anchored,
    onlyPagePop: _onlyPagePop,
  );

  /// The router of the `MaterialApp.router` (or `WidgetsApp.router`) above
  /// [context]: from a screen or a dialog of its navigator.
  ///
  /// The router comes back bound to [context]: [go], [push], [replace],
  /// [pushReplacement] and [pushAndRemoveUntil] through it give the route
  /// they open the [RouteAnchor]s above [context], read at the call, as
  /// its `RouteReferrer`s. Equal to the router (`==`), not identical;
  /// everything else is the router's. An app's own implementation in a
  /// [TypedRouterScope] comes back as it is.
  ///
  /// Does not rebuild [context] on navigation; listen to the router for
  /// that. Throws [FlutterError] when there is no router above.
  static TypedRouter of(BuildContext context) =>
      AnchoredNavigationScope.boundAt(
        context,
        TypedRouterScope.routerOf(context),
      );

  /// This router, whose navigations that open a page give it [value] as
  /// its `RouteReferrer` of [T]: for a navigation without a context, such
  /// as a deep link or a service. Chains with more types; the last value
  /// of a [T] wins, over a [RouteAnchor] of [T] above the context of a
  /// router from [of] too. The router itself stays as it is: its next
  /// navigation gives no referrer.
  ///
  /// ```dart
  /// router.anchoredAt(const Place.deepLink('promo')).push(const OfferRoute());
  /// ```
  TypedRouter anchoredAt<T extends Object>(T value) =>
      AnchoredRouter(this, _anchored).anchoredAt(value);

  /// What is on screen now. Starts at the initial route and its ancestors;
  /// stays readable after [dispose].
  ///
  /// Before the router is first shown, it is the requested state: the
  /// redirects check it when the router is shown.
  TypedRouterState get state => _controller.state;

  /// Replaces the stack with [route] and the routes above it in the tree;
  /// shown in the next frame (a dialog after it: see [TypedRouter]).
  /// Entries of the common prefix that hold equal routes stay, with their
  /// screens' state, and show the new values (callbacks outside `fields`),
  /// as go_router's `go` to the same location; with the same values
  /// (`identical`) nothing changes. The pushes of removed entries complete
  /// with `null`. Asked for while widgets build, it applies after the
  /// frame (debug reports it).
  void go(TypedRoute<Object?> route) =>
      _anchored.go(route, CapturedAnchors.none);

  /// Puts [route] on top as a new entry, without its ancestors, shown in
  /// the next frame (a dialog after it: see [TypedRouter]). In tabs on
  /// screen, a route of another tab goes into the active one, as with
  /// go_router. Completes
  /// with the result the page is popped with ([pop] or a native
  /// `Navigator.pop(context, result)`), or `null` when it leaves another
  /// way. Throws [ArgumentError] when [route]'s type has no node.
  Future<T?> push<T>(TypedRoute<T> route) =>
      _anchored.push(route, CapturedAnchors.none);

  /// Closes the top route, as `Navigator.pop` and go_router's `pop`: a
  /// dialog (or another route pushed without a page) above the top page
  /// closes first, with [result]; else the top entry leaves and its [push]
  /// completes with [result]. The page leaves its navigator at once, as
  /// with `Navigator.pop`: a dialog shown right after lands on the page
  /// below. The state changes inside the navigator's pop, so a listener of
  /// the router that shows a dialog right then meets the navigator's lock,
  /// as with `Navigator.pop`: show it after the call. The deepest navigator
  /// on screen that can pop goes first: a dialog in a shell's navigator too.
  /// `PopScope` is not asked, as with `Navigator.pop`; `onExit` is.
  ///
  /// Throws [StateError] when nothing can close (see [canPop]) and
  /// [ArgumentError], before anything changes, when the top route's [push]
  /// awaits another type (`Navigator.pop` refuses it too).
  @optionalTypeArgs
  void pop<T>([T? result]) =>
      _buildPhase.run(NavigationKind.pop, () => _topRoutePop.pop(result));

  /// Whether [pop] can close something: a dialog on screen, or a page above
  /// another while the error screen is not shown.
  bool get canPop => _topRoutePop.canPop;

  /// Removes entries from the top until [predicate] holds for the top
  /// route; throws [StateError] and changes nothing when none matches.
  /// Like `Navigator.popUntil`, it closes the routes without a page
  /// (dialogs, sheets, routes pushed with `Navigator.push`) above the page
  /// it keeps, in its navigator and the ones around it; observers hear them
  /// popped. When `onExit` refuses, nothing closes.
  void popUntil(bool Function(TypedRoute<Object?> route) predicate) =>
      _buildPhase.run(
        NavigationKind.popUntil,
        () => _operations.popUntil(predicate),
      );

  /// Shows [route] in the top page, updated in place, as go_router's
  /// `replace`: the same page, no transition, and the screen keeps its
  /// state (give the screen `key: ValueKey(route)` for a fresh one). When
  /// [route] stands in other levels or its node makes another kind of page,
  /// it gets a new page, as with [pushReplacement]. The replaced push
  /// completes with `null`. Returns the push of [route], as [push] does.
  ///
  /// The navigator only updates the page, so its observers hear nothing,
  /// as with go_router's `replace`; the router's listeners hear the change
  /// (`Navigator.replace` tells observers `didReplace`). With nothing below
  /// the top entry, the routes above [route] in the tree come below it, as
  /// with [go]; the top page follows the same rule either way.
  Future<T?> replace<T>(TypedRoute<T> route) =>
      _anchored.replace(route, CapturedAnchors.none);

  /// Shows [route] in a new page in place of the top one, with a
  /// transition, as `Navigator.pushReplacement`, whether or not entries lie
  /// below; the replaced push completes with `null`. Returns the push of
  /// [route], as [push] does.
  Future<T?> pushReplacement<T>(TypedRoute<T> route) =>
      _anchored.pushReplacement(route, CapturedAnchors.none);

  /// [popUntil] [predicate], then [push] [route], as one navigation. When
  /// [predicate] holds for no route, [route] stays alone, as with
  /// `Navigator.pushAndRemoveUntil` (where [popUntil] throws).
  Future<T?> pushAndRemoveUntil<T>(
    TypedRoute<T> route,
    bool Function(TypedRoute<Object?> route) predicate,
  ) => _anchored.pushAndRemoveUntil(route, predicate, CapturedAnchors.none);

  /// The state `go(route)` would build from the current state: [route]
  /// with the routes above it, as the target a redirect receives.
  ///
  /// For calling a redirect on its own in a test, as go_router tests build
  /// a `GoRouterState`. Most redirect tests go through the app instead:
  /// show the router, change the session fake, read [state]. Runs no
  /// redirects, commits nothing and works before the router is shown.
  /// Throws [ArgumentError] when [route]'s type has no node.
  ///
  /// ```dart
  /// final target = router.stateAfterGo(const AccountRoute());
  /// final context = tester.element(find.byType(HomeScreen));
  ///
  /// expect(
  ///   appRedirect(context, target),
  ///   const SignInRoute(returnTo: AccountRoute()),
  /// );
  /// ```
  @visibleForTesting
  TypedRouterState stateAfterGo(TypedRoute<Object?> route) =>
      _operations.plannedGo(route);

  /// The state `push(route)` would build: the current stack with [route]
  /// on top, as the target a redirect receives.
  ///
  /// The [push] counterpart of [stateAfterGo]; the same rules apply.
  /// Throws [ArgumentError] when [route]'s type has no node.
  @visibleForTesting
  TypedRouterState stateAfterPush(TypedRoute<Object?> route) =>
      _operations.plannedPush(route);

  /// Runs the redirects over the whole stack, as a notification of
  /// `refreshListenable` does: if one redirects, the stack becomes its
  /// target with the routes above it. Does nothing while the router is not
  /// shown.
  void refresh() => _buildPhase.run(NavigationKind.recheck, _recheck.recheck);

  /// The root navigator, or `null` while the router is not mounted in a
  /// widget tree. For code outside the widget tree that shows dialogs or
  /// overlays: `router.navigator?.overlay`.
  NavigatorState? get navigator => _delegate.navigator;

  /// The `name` of the [RouteNode] that shows [route], as the page's
  /// `RouteSettings.name`; `null` for a node without one. Works for any
  /// route of the tree, on screen or not.
  ///
  /// Throws [ArgumentError] when no node shows routes of [route]'s type,
  /// as a navigation to it does.
  ///
  /// ```dart
  /// router.addListener(() {
  ///   clarity.setScreenName(router.nameOf(router.state.top) ?? 'unnamed');
  /// });
  /// ```
  String? nameOf(TypedRoute<Object?> route) => _tree.nameOf(route);

  /// The navigator of [slot] (a `ShellNode`'s or `BranchNode`'s
  /// `navigatorSlot`) on the active path, nearest the top: for code outside
  /// the shell's widgets that shows a dialog in it, as go_router apps use a
  /// shell's navigator key. [NavigatorSlot.root] gives [navigator]. `null`
  /// while the router is not shown, or when no shell of [slot] is on the
  /// active path. Inside the shell, `Navigator.of(context)` is that
  /// navigator already.
  ///
  /// ```dart
  /// final navigator = router.navigatorOf(roomsSlot);
  /// if (navigator != null) showDialog(context: navigator.context, ...);
  /// ```
  NavigatorState? navigatorOf(NavigatorSlot slot) =>
      _slotNavigators.of(slot, navigator, _controller.state);

  /// For [Router]; not meant to be called by the app.
  @override
  RouterDelegate<Object> get routerDelegate => _delegate;

  /// `null`: the router neither reads nor reports URLs; routes are
  /// values, and the app turns its own links into `go` or `push`.
  @override
  RouteInformationParser<Object>? get routeInformationParser => null;

  /// `null`: the router neither reads nor reports URLs.
  @override
  RouteInformationProvider? get routeInformationProvider => null;

  /// Sends the platform's back button to `maybePop` of the current
  /// navigators, the deepest shell or branch first: a dialog closes first,
  /// `PopScope` can block, then the top page leaves; on the first page the
  /// platform closes the app.
  @override
  BackButtonDispatcher get backButtonDispatcher => _backButtonDispatcher;

  /// Calls [listener] after every navigation that changes [state].
  ///
  /// Throws [StateError] after [dispose].
  @override
  void addListener(VoidCallback listener) => _controller.addListener(listener);

  /// Stops calling [listener]. Allowed after [dispose], so a widget can
  /// clean up after the router is gone.
  @override
  void removeListener(VoidCallback listener) =>
      _controller.removeListener(listener);

  /// Releases the router: stops listening to `refreshListenable`, drops
  /// the listeners and ends every route on the stack.
  ///
  /// [state] stays readable; adding a listener, navigating or disposing
  /// again throws [StateError].
  void dispose() {
    _refreshListenable?.removeListener(refresh);
    _confirmed.dispose();
    _controller.dispose();
  }

  /// Equal to itself and to its views from [of] and [anchoredAt].
  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is AnchoredRouter && other.isViewOf(this);

  @override
  int get hashCode => identityHashCode(this);

  /// `TypedRouter(RoomsRoute() > RoomRoute(RoomId(7)))`, for logs and test
  /// failures.
  @override
  String toString() => 'TypedRouter($state)';
}
