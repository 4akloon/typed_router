import 'package:flutter/widgets.dart';
import 'package:typed_router/src/exit/exit_back_gate.dart';
import 'package:typed_router/src/exit/last_page_exit.dart';
import 'package:typed_router/src/page/on_screen_gate.dart';
import 'package:typed_router/src/page/page_factory.dart';
import 'package:typed_router/src/page/page_request.dart';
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
  /// [lastPageExit] asks before back leaves the app from the only page.
  RoutePages({
    required this._tree,
    required this._pageFactory,
    required this._lastPageExit,
  });

  final RouteTree _tree;
  final PageFactory _pageFactory;
  final LastPageExit _lastPageExit;

  /// The page of [entry].
  Page<Object?> pageFor(NavigationEntry entry) {
    final node = _tree.nodeFor(entry.route);
    return created(
      node.pageFactoryOr(_pageFactory),
      PageRequest(
        key: ValueKey(entry.page),
        name: node.name,
        child: contentFor(entry),
      ),
      node.describe(entry.route),
    );
  }

  /// The page of [entry]'s route in a split's stack ([SplitStackSlot]).
  Page<Object?> stackPageFor(NavigationEntry entry) {
    final node = _tree.nodeFor(entry.route);
    return created(
      node.pageFactoryOr(_pageFactory),
      PageRequest(
        key: ValueKey(entry.page),
        name: node.name,
        child: SplitStackSlot(entry: entry, child: contentFor(entry)),
      ),
      node.describe(entry.route),
    );
  }

  /// The page of [entry]'s route in its split column's navigator: the
  /// route's page behind a [SplitColumnGate], keyed as the column's own.
  Page<Object?> columnPageFor(NavigationEntry entry) {
    final node = _tree.nodeFor(entry.route);
    return created(
      node.pageFactoryOr(_pageFactory),
      PageRequest(
        key: ValueKey<SplitColumnKey>(ColumnRouteKey(entry.page)),
        name: node.name,
        child: SplitColumnGate(entry: entry, child: contentFor(entry)),
      ),
      node.describe(entry.route),
    );
  }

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
    return KeyedSubtree(
      key: entry.screenKey,
      child: OnScreenGate(
        entry: entry,
        child: _withExitGate(
          node,
          entry,
          Builder(builder: (context) => node.buildScreen(context, entry.route)),
        ),
      ),
    );
  }

  /// [screen] behind an [ExitBackGate] when [node] asks before it leaves.
  Widget _withExitGate(
    RouteNode<TypedRoute<Object?>> node,
    NavigationEntry entry,
    Widget screen,
  ) => node.asksOnExit
      ? ExitBackGate(entry: entry, lastPageExit: _lastPageExit, child: screen)
      : screen;

  /// The page [factory] creates for [request], which shows [description];
  /// throws [StateError] when the factory dropped the request's key or name.
  Page<Object?> created(
    PageFactory factory,
    PageRequest request,
    String description,
  ) {
    final page = factory.createPage(request);
    if (page.key != request.key) {
      throw StateError(
        '${factory.runtimeType} created a page for $description without '
        'request.key. Pass `key: request.key` to the page.',
      );
    }
    if (page.name != request.name) {
      throw StateError(
        '${factory.runtimeType} created a page for $description without '
        'request.name. Pass `name: request.name` to the page.',
      );
    }
    return page;
  }
}
