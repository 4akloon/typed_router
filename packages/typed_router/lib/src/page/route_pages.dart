import 'package:flutter/widgets.dart';
import 'package:typed_router/src/exit/back_pop.dart';
import 'package:typed_router/src/exit/exit_back_gate.dart';
import 'package:typed_router/src/exit/last_page_exit.dart';
import 'package:typed_router/src/page/on_screen_gate.dart';
import 'package:typed_router/src/page/page_factory.dart';
import 'package:typed_router/src/page/page_request.dart';
import 'package:typed_router/src/page/page_state_scope.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/split/split_column_gate.dart';
import 'package:typed_router/src/split/split_column_key.dart';
import 'package:typed_router/src/split/split_stack_slot.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/tree/route_tree.dart';
import 'package:typed_router/src/tree/tree_node.dart';

// A node without a name is named by its route type (a branch by its type)
// in these messages; type names are readable in debug builds, where these
// errors are met.
// ignore_for_file: avoid_type_to_string

/// Makes the page of one route entry: its node builds the screen, the
/// node's own factory or the router's makes the page, keyed by the entry.
class RoutePages {
  /// Creates pages for routes of `tree`, with `pageFactory` for nodes that
  /// have no factory of their own.
  /// [lastPageExit] asks before back leaves the app from the only page,
  /// [backPop] pops a page whose node has `onExit` on back.
  RoutePages({
    required this._tree,
    required this._pageFactory,
    required this._lastPageExit,
    required this._backPop,
  });

  final RouteTree _tree;
  final PageFactory _pageFactory;
  final LastPageExit _lastPageExit;
  final BackPop _backPop;

  /// The page of [entry].
  Page<Object?> pageFor(NavigationEntry entry) =>
      _routePage(entry, ValueKey(entry.page), contentFor(entry));

  /// The page of [entry]'s route in a split's stack ([SplitStackSlot]).
  Page<Object?> stackPageFor(NavigationEntry entry) => _routePage(
    entry,
    ValueKey(entry.page),
    SplitStackSlot(entry: entry, child: contentFor(entry)),
  );

  /// The page of [entry]'s route in its split column's navigator: the
  /// route's page behind a [SplitColumnGate], keyed as the column's own.
  Page<Object?> columnPageFor(NavigationEntry entry) => _routePage(
    entry,
    ValueKey<SplitColumnKey>(ColumnRouteKey(entry.page)),
    SplitColumnGate(entry: entry, child: contentFor(entry)),
  );

  /// The blank page under [entry]'s route in its column, so the route can
  /// pop; it shows the placeholder of [left]'s level, the column left of it.
  Page<Object?> columnBlankPageFor(
    NavigationEntry entry,
    NavigationEntry left,
    SplitShellNode<Object?> split,
  ) => created(
    split.pageFactoryOr(_pageFactory),
    PageRequest(
      key: ValueKey<SplitColumnKey>(ColumnBlankKey(entry.page)),
      child: placeholderFor(left),
    ),
    'the blank page of a column',
  );

  /// The placeholder of [entry]'s level; an empty box without one.
  Widget placeholderFor(NavigationEntry entry) => Builder(
    builder: (context) =>
        _tree.nodeFor(entry.route).buildPlaceholder(context, entry.route),
  );

  /// Whether the node of [entry] has a placeholder.
  bool hasPlaceholder(NavigationEntry entry) =>
      _tree.nodeFor(entry.route).hasPlaceholder;

  /// The content of [entry]'s page under its screen key, so it moves with
  /// its state between a split's stack and its columns.
  Widget contentFor(NavigationEntry entry) {
    final node = _tree.nodeFor(entry.route);
    // The referrers stand above the screen's key: replacing the route in
    // place with another number of them moves the screen's state along.
    return entry.anchors.wrap(
      KeyedSubtree(
        key: entry.screenKey,
        child: PageStateScope(
          entry: entry,
          child: OnScreenGate(
            entry: entry,
            child: _withExitGate(
              node,
              entry,
              Builder(
                builder: (context) => node.buildScreen(context, entry.route),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The page of [entry]'s route keyed [key] around [child], typed by the
  /// route's result.
  Page<Object?> _routePage(NavigationEntry entry, LocalKey key, Widget child) {
    final node = _tree.nodeFor(entry.route);
    final request = PageRequest(key: key, name: node.name, child: child);
    final factory = node.pageFactoryOr(_pageFactory);
    return _checked(
      entry.pageFrom(factory, request),
      factory,
      request,
      node.describe(entry.route),
    );
  }

  /// [screen] behind an [ExitBackGate] when [node] asks before it leaves.
  Widget _withExitGate(
    RouteNode<TypedRoute<Object?>> node,
    NavigationEntry entry,
    Widget screen,
  ) => node.asksOnExit
      ? ExitBackGate(
          entry: entry,
          lastPageExit: _lastPageExit,
          backPop: _backPop,
          child: screen,
        )
      : screen;

  /// The page [factory] creates for [request], which shows [description];
  /// throws [StateError] when the factory dropped the request's key; in
  /// debug, fails an assertion when it dropped the name.
  Page<Object?> created(
    PageFactory factory,
    PageRequest request,
    String description,
  ) => _checked(
    factory.createPage<Object?>(request),
    factory,
    request,
    description,
  );

  Page<Object?> _checked(
    Page<Object?> page,
    PageFactory factory,
    PageRequest request,
    String description,
  ) {
    if (page.key != request.key) {
      throw StateError(
        '${factory.runtimeType} created a page for $description without '
        'request.key. Pass `key: request.key` to the page.',
      );
    }
    // A name lost loses the screen in analytics, not the stack: debug only,
    // so a release build still works.
    assert(
      page.name == request.name,
      '${factory.runtimeType} created a page for $description without '
      'request.name. Pass `name: request.name` to the page.',
    );
    return page;
  }
}
