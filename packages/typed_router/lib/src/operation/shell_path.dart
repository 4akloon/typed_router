import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/shell_level.dart';
import 'package:typed_router/src/tree/nesting.dart';
import 'package:typed_router/src/tree/route_tree.dart';

/// Decides which levels (shell instances, branches of tabs) a new entry stands
/// in.
///
/// The rule: reuse as many existing navigators as possible. A route joins
/// the levels of the entry right below it; for `go` it may instead take
/// over the levels of an entry it replaces: the same shell instance, and
/// for tabs the same instance in the route's branch (a branch switch).
/// Whichever reuses more levels wins; every level past them is new.
class ShellPath {
  /// Creates the path finder for routes of [_tree].
  ShellPath(this._tree);

  final RouteTree _tree;

  /// The levels for [route] right above an entry inside [below], or taking
  /// over one of [replaceable] (the levels of the entries the navigation
  /// replaces). Throws [ArgumentError] when [route]'s type has no node.
  List<ShellLevel> levelsFor(
    TypedRoute<Object?> route, {
    required List<ShellLevel> below,
    Iterable<List<ShellLevel>> replaceable = const [],
  }) {
    final nestings = _tree.nestingsOf(route);
    var reused = _joined(nestings, below);
    for (final levels in replaceable) {
      final takenOver = _takenOver(nestings, levels);
      if (takenOver.length > reused.length) reused = takenOver;
    }
    return [
      ...reused,
      for (final nesting in nestings.skip(reused.length)) _new(nesting),
    ];
  }

  /// The levels for [route] pushed right above an entry inside [below], as
  /// go_router's push: where [below] stands in a branch of the tabs the route's
  /// branch belongs to, the route joins the branch on screen rather than
  /// starting new tabs. Throws [ArgumentError] when [route]'s type has no node.
  List<ShellLevel> levelsPushedAbove(
    TypedRoute<Object?> route, {
    required List<ShellLevel> below,
  }) {
    final nestings = _tree.nestingsOf(route);
    return _completed(nestings, _pushedReuse(nestings, below));
  }

  /// The levels for [route] put in place of an entry inside [replaced],
  /// above an entry inside [below]: as [levelsPushedAbove], but the shells
  /// and tabs of [replaced] that the route stands in stay, as go_router's
  /// `replace` keeps a shell's navigator.
  List<ShellLevel> levelsReplacing(
    TypedRoute<Object?> route, {
    required List<ShellLevel> below,
    required List<ShellLevel> replaced,
  }) {
    final nestings = _tree.nestingsOf(route);
    final pushed = _pushedReuse(nestings, below);
    final kept = _takenOver(nestings, replaced);
    return _completed(nestings, kept.length > pushed.length ? kept : pushed);
  }

  List<ShellLevel> _pushedReuse(
    List<Nesting> nestings,
    List<ShellLevel> below,
  ) {
    final reused = _joined(nestings, below);
    final depth = reused.length;
    if (depth < nestings.length &&
        depth < below.length &&
        below[depth].takenOverFor(nestings[depth]) != null) {
      reused.add(below[depth]);
    }
    return reused;
  }

  List<ShellLevel> _completed(
    List<Nesting> nestings,
    List<ShellLevel> reused,
  ) => [
    ...reused,
    for (final nesting in nestings.skip(reused.length)) _new(nesting),
  ];

  /// The levels of [levels] that are instances of [nestings], from the
  /// outer one, until the first that is not.
  List<ShellLevel> _joined(List<Nesting> nestings, List<ShellLevel> levels) =>
      levels.take(_joinedDepth(nestings, levels)).toList();

  int _joinedDepth(List<Nesting> nestings, List<ShellLevel> levels) {
    var depth = 0;
    while (depth < nestings.length &&
        depth < levels.length &&
        levels[depth].isInstanceOf(nestings[depth])) {
      depth++;
    }
    return depth;
  }

  /// As [_joined], and where [levels] hold another branch of the same tabs
  /// instance, that instance's branch of the route; nothing deeper, since
  /// the rest of the other branch is not the route's.
  List<ShellLevel> _takenOver(List<Nesting> nestings, List<ShellLevel> levels) {
    final reused = _joined(nestings, levels);
    final depth = reused.length;
    if (depth < nestings.length && depth < levels.length) {
      if (levels[depth].takenOverFor(nestings[depth]) case final other?) {
        reused.add(other);
      }
    }
    return reused;
  }

  ShellLevel _new(Nesting nesting) => switch (nesting) {
    ShellNesting(:final node) => ShellEntry(node),
    SplitNesting(:final node) => SplitEntry(node),
    BranchNesting(:final node, :final branch) => TabsEntry(node).branch(branch),
  };
}
