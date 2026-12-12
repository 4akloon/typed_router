part of 'shell_level.dart';

/// One instance of a [SplitShellNode] in the state: the entries inside it
/// share it, and it owns the split's navigator.
///
/// Identity-based, like [ShellEntry]: two instances of the same node are
/// two splits.
class SplitEntry extends ShellLevel {
  /// A new instance of [node].
  SplitEntry(this.node);

  /// The split this level shows.
  final SplitShellNode<Object?> node;

  @override
  NavigatorSlot? get slot => node.navigatorSlot;

  @override
  bool isInstanceOf(Nesting nesting) =>
      nesting is SplitNesting && identical(nesting.node, node);

  @override
  ShellLevel? takenOverFor(Nesting nesting) =>
      isInstanceOf(nesting) ? this : null;

  /// Side by side, the navigator of the column on top: the top route's,
  /// or the nested level's on top; stacked, the split's own navigator.
  @override
  NavigatorState? navigatorIn(TypedRouterState state) {
    final inside = [
      for (final entry in state.entries)
        if (entry.isIn(this)) entry,
    ];
    if (inside.isEmpty) return navigatorKey.currentState;
    final top = inside.last;
    final depth = top.levels.indexOf(this) + 1;
    final column = depth == top.levels.length
        ? top.page.columnNavigatorKey
        : top.levels[depth].columnNavigatorKey;
    return column.currentState ?? navigatorKey.currentState;
  }

  @override
  String toString() => 'SplitEntry(${identityHashCode(this)})';
}
