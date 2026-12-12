import 'package:flutter/widgets.dart';
import 'package:typed_router/src/anchor/anchored_navigation.dart';
import 'package:typed_router/src/exit/back_pop.dart';
import 'package:typed_router/src/exit/confirmed_navigation.dart';
import 'package:typed_router/src/exit/exit_questions.dart';
import 'package:typed_router/src/exit/last_page_exit.dart';
import 'package:typed_router/src/observer/router_observers.dart';
import 'package:typed_router/src/observer/typed_router_observer.dart';
import 'package:typed_router/src/operation/navigation_planner.dart';
import 'package:typed_router/src/operation/pop_until_dialogs.dart';
import 'package:typed_router/src/operation/stack_operations.dart';
import 'package:typed_router/src/page/navigator_observers.dart';
import 'package:typed_router/src/page/navigator_pages.dart';
import 'package:typed_router/src/page/page_factory.dart';
import 'package:typed_router/src/page/route_pages.dart';
import 'package:typed_router/src/redirect/redirect_resolver.dart';
import 'package:typed_router/src/redirect/redirects.dart';
import 'package:typed_router/src/redirect/router_mount.dart';
import 'package:typed_router/src/redirect/stack_recheck.dart';
import 'package:typed_router/src/result/result_completion.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/router/only_page_pop.dart';
import 'package:typed_router/src/router/only_page_replacement.dart';
import 'package:typed_router/src/router/root_navigator.dart';
import 'package:typed_router/src/tabs/tabs_switching.dart';
import 'package:typed_router/src/transaction/build_phase_navigation.dart';
import 'package:typed_router/src/transaction/entry_lifecycles.dart';
import 'package:typed_router/src/transaction/frame_phase.dart';
import 'package:typed_router/src/transaction/navigation_controller.dart';
import 'package:typed_router/src/transaction/pageless_routes.dart';
import 'package:typed_router/src/transaction/retired_navigators.dart';
import 'package:typed_router/src/tree/no_parent_route.dart';
import 'package:typed_router/src/tree/route_tree.dart';
import 'package:typed_router/src/tree/tree_node.dart';
import 'package:typed_router/src/tree/unnamed_nodes.dart';

/// The collaborators of one `TypedRouter`, wired from its constructor's
/// arguments, so the router itself only delegates. Validates while wiring:
/// the tree, the initial route and the redirect limit throw [ArgumentError].
class RouterParts {
  /// Wires the collaborators of a router; see `TypedRouter.new` for the
  /// arguments.
  factory RouterParts({
    required List<TreeNode<NoParentRoute>> routes,
    required TypedRoute<Object?> initialRoute,
    required PageFactory pageFactory,
    required RouterRedirect? redirect,
    required int redirectLimit,
    required Widget Function(BuildContext context, Object error)? errorBuilder,
    required List<NavigatorObserver> observers,
    required GlobalKey<NavigatorState>? navigatorKey,
    required List<TypedRouterObserver> routerObservers,
  }) {
    final pagelessRoutes = PagelessRoutes();
    final navigatorObservers = NavigatorObservers(observers, pagelessRoutes);
    final tree = RouteTree(routes);
    final observing = RouterObservers(routerObservers);
    assert(UnnamedNodes(tree).warn(observing), 'Only warns.');
    final mount = RouterMount();
    final rootNavigator = RootNavigator(mount, navigatorKey ?? GlobalKey());
    final redirects = Redirects(
      resolver: RedirectResolver(tree: tree, routerRedirect: redirect),
      mount: mount,
      redirectLimit: redirectLimit,
    );
    final exitQuestions = ExitQuestions(
      tree,
      () => rootNavigator.current?.context,
      observing,
    );
    // Back pops through the operations, made after the planner and pages.
    late final StackOperations operations;
    final routePages = RoutePages(
      tree: tree,
      pageFactory: pageFactory,
      lastPageExit: LastPageExit(exitQuestions),
      backPop: BackPop(() => operations),
    );
    final planner = NavigationPlanner.over(tree, routePages);
    final framePhase = FramePhase.scheduler(hasBinding: () => mount.isShown);
    final controller = NavigationController(
      initialState: planner.startingAt(initialRoute),
      framePhase: framePhase,
      entryLifecycle: EntryLifecycles([
        const ResultCompletion(),
        RetiredNavigators(pagelessRoutes),
      ]),
      observers: observing,
    );
    final recheck = StackRecheck(controller, planner, redirects);
    final confirmed = ConfirmedNavigation(controller, exitQuestions, recheck);
    operations = StackOperations(
      controller,
      confirmed,
      planner,
      redirects,
      PopUntilDialogs(framePhase, rootNavigator, controller),
    );
    final buildPhase = BuildPhaseNavigation(framePhase, controller, observing);
    final replacement = OnlyPageReplacement(framePhase);
    return RouterParts._(
      controller: controller,
      operations: operations,
      recheck: recheck,
      pages: NavigatorPages.withLevels(
        routePages: routePages,
        switchingFor: (tabs) => TabsSwitching(operations, tabs, buildPhase),
        pageFactory: pageFactory,
        observers: navigatorObservers,
        pagelessRoutes: pagelessRoutes,
        errorBuilder: errorBuilder,
      ),
      mount: mount,
      observers: navigatorObservers,
      rootNavigator: rootNavigator,
      tree: tree,
      confirmed: confirmed,
      buildPhase: buildPhase,
      anchored: AnchoredNavigation(
        operations.forward,
        buildPhase,
        rootNavigator,
      ),
      onlyPagePop: OnlyPagePop(controller, observing, replacement),
    );
  }

  RouterParts._({
    required this.controller,
    required this.operations,
    required this.recheck,
    required this.pages,
    required this.mount,
    required this.observers,
    required this.rootNavigator,
    required this.tree,
    required this.confirmed,
    required this.buildPhase,
    required this.anchored,
    required this.onlyPagePop,
  });

  /// The observers of the root navigator and of the nested ones.
  final NavigatorObservers observers;

  /// Owns the state.
  final NavigationController controller;

  /// Carries out `go`, `push`, `pop` and the rest.
  final StackOperations operations;

  /// Runs the redirects over the whole stack.
  final StackRecheck recheck;

  /// Turns the state into the navigator's pages.
  final NavigatorPages pages;

  /// Whether the router is shown.
  final RouterMount mount;

  /// The root navigator's key, and the navigator while it is shown.
  final RootNavigator rootNavigator;

  /// The node of every route type.
  final RouteTree tree;

  /// Commits the operations once the pages they remove agree to leave.
  final ConfirmedNavigation confirmed;

  /// Holds a navigation asked for while widgets build until the frame ends.
  final BuildPhaseNavigation buildPhase;

  /// The navigations that open a page, with the anchors of their call.
  final AnchoredNavigation anchored;

  /// Keeps the only page a navigator popped by itself, and reports it.
  final OnlyPagePop onlyPagePop;
}
