part of 'tree_node.dart';

/// A shell that shows the last pages of its stack side by side on a wide
/// box, Miller columns, and as an ordinary stack on a narrow one: rooms |
/// room, users | user → user | games.
///
/// A [ShellNode] in everything else: one navigator, transparent for [P],
/// not in `TypedRouterState.routes`. The state does not depend on the
/// width: `[UsersRoute(), UserRoute(7), UserGamesRoute(7)]` is the same
/// stack in both forms, so `go`, `push`, back, `Navigator.pop`, results,
/// `PopScope` and `onExit` work as in a stack.
///
/// Wide, the split shows its last [maximumColumns] columns: the routes of
/// its stack and, after the top one, its `RouteNode.placeholder`. A top
/// without a placeholder is the last column and takes the rest of the row.
/// Every route's column is a page of its own, in a navigator of its own:
/// its `AppBar` back button, `PopScope` and `Navigator.pop` work natively.
/// The first column has no back button; the back button or `pop` of any
/// other closes it and every column right of it. The back gesture belongs
/// to the deepest column. Columns change at once; a nested shell is a
/// column only on top. The placeholder is part of the frame.
///
/// A change of width moves the pages into other navigators: a dialog or a
/// sheet opened in one closes with `null`; open it with
/// `useRootNavigator: true` to keep it. A page over every column takes
/// `RouteNode.parentNavigatorSlot`.
///
/// ```dart
/// SplitShellNode<NoParentRoute>(
///   maximumColumns: (size) => size.width ~/ 360,
///   children: [
///     RouteNode<UsersRoute>(
///       build: (context, users) => const UsersPage(),
///       placeholder: (context, users) => const Text('Pick a user'),
///       children: [
///         RouteNode<UserRoute>(
///           build: (context, user) => UserPage(user.id),
///         ).withParent((user) => const UsersRoute()),
///       ],
///     ),
///   ],
/// )
/// ```
///
/// A subclass passes everything to the super constructor and overrides
/// nothing. Experimental until 1.0.
class SplitShellNode<P> extends TreeNode<P> {
  /// A split of [children], with as many columns as [maximumColumns] says.
  const SplitShellNode({
    required this.maximumColumns,
    required this.children,
    this.builder,
    this.pageFactory,
    this.redirect,
    this.navigatorSlot,
  });

  /// How many columns fit side by side in a box of [size]; fewer than 2
  /// shows an ordinary stack.
  ///
  /// [size] is the split's own box, not the window: a split beside a rail
  /// or inside a tab gets less. Asked during layout on every size change,
  /// so keep it plain arithmetic.
  final int Function(Size size) maximumColumns;

  /// The nodes shown in the split's navigator. At least one.
  final List<TreeNode<P>> children;

  /// Lays the [SplitColumn]s on screen out, left to right.
  ///
  /// Size a column by its route: `column.route is WideColumn ? 2 : 1`, with
  /// an interface of the app's own on its route classes. Put each column's
  /// `child` in the tree exactly once. A narrow split gives one
  /// [RouteColumn] with the navigator. When `null`, a [Row] where every
  /// column but the last takes `1 / maximumColumns` of the width and the
  /// last the rest.
  final Widget Function(
    BuildContext context,
    TypedRouterState state,
    List<SplitColumn> columns,
  )?
  builder;

  /// As [ShellNode.pageFactory]: the factory of the split's own page.
  final PageFactory? pageFactory;

  /// As [ShellNode.redirect]: guards every route inside the split.
  final TypedRoute<Object?>? Function(
    BuildContext context,
    TypedRouterState target,
  )?
  redirect;

  /// As [ShellNode.navigatorSlot]: lets routes inside be placed on the
  /// split's navigator from deeper shells.
  final NavigatorSlot? navigatorSlot;

  /// Runs [redirect], if any.
  @internal
  TypedRoute<Object?>? redirectFor(
    BuildContext context,
    TypedRouterState target,
  ) => redirect?.call(context, target);

  /// This node's [pageFactory], or [routerFactory] when it has none.
  @internal
  PageFactory pageFactoryOr(PageFactory routerFactory) =>
      pageFactory ?? routerFactory;

  /// How many columns fit in a box of [size]; fails on a negative answer.
  @internal
  int columnsAt(Size size) {
    final columns = maximumColumns(size);
    if (columns < 0) {
      throw ArgumentError.value(
        columns,
        'maximumColumns',
        'A SplitShellNode needs 0 or more columns for $size.',
      );
    }
    return columns;
  }

  /// The frame: [builder]'s, or a [SplitDefaultLayout] without one.
  @internal
  Widget frameFor(
    BuildContext context,
    TypedRouterState state,
    List<SplitColumn> columns,
    int maximumColumns,
  ) => switch (builder) {
    final builder? => builder(context, state, columns),
    null => SplitDefaultLayout(
      columns: columns,
      maximumColumns: maximumColumns,
    ),
  };
}
