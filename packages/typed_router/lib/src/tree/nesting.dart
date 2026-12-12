import 'package:flutter/widgets.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/tree/tree_node.dart';

/// How a route is nested in the tree: inside a shell, or inside one branch of
/// tabs. Each nesting gives the route a navigator of its own on the stack. A
/// value: two nestings are equal when they name the same node (and branch).
sealed class Nesting {
  const Nesting();

  /// The shell or tabs node; its redirect guards every nesting of it.
  TreeNode<Object?> get node;

  /// Runs the level's redirect for [target]; `null` lets it through.
  TypedRoute<Object?>? redirectFor(
    BuildContext context,
    TypedRouterState target,
  );
}

/// Nesting inside a [ShellNode].
class ShellNesting extends Nesting {
  /// Creates the nesting inside [node].
  const ShellNesting(this.node);

  /// The shell.
  @override
  final ShellNode<Object?> node;

  @override
  TypedRoute<Object?>? redirectFor(
    BuildContext context,
    TypedRouterState target,
  ) => node.redirectFor(context, target);

  @override
  bool operator ==(Object other) =>
      other is ShellNesting && identical(other.node, node);

  @override
  int get hashCode => identityHashCode(node);

  @override
  String toString() => 'ShellNesting(${identityHashCode(node)})';
}

/// Nesting inside a [SplitShellNode].
class SplitNesting extends Nesting {
  /// The nesting of [node].
  const SplitNesting(this.node);

  /// The split.
  @override
  final SplitShellNode<Object?> node;

  @override
  TypedRoute<Object?>? redirectFor(
    BuildContext context,
    TypedRouterState target,
  ) => node.redirectFor(context, target);

  @override
  bool operator ==(Object other) =>
      other is SplitNesting && identical(other.node, node);

  @override
  int get hashCode => identityHashCode(node);

  @override
  String toString() => 'SplitNesting(${identityHashCode(node)})';
}

/// Nesting inside one branch of a [StatefulShellNode].
class BranchNesting extends Nesting {
  /// Creates the nesting inside [branch] of [node].
  const BranchNesting(this.node, this.branch);

  /// The tabs node.
  @override
  final StatefulShellNode node;

  /// The type naming the branch.
  final Type branch;

  @override
  TypedRoute<Object?>? redirectFor(
    BuildContext context,
    TypedRouterState target,
  ) => node.redirectFor(context, target);

  @override
  bool operator ==(Object other) =>
      other is BranchNesting &&
      identical(other.node, node) &&
      other.branch == branch;

  @override
  int get hashCode => Object.hash(identityHashCode(node), branch);

  @override
  String toString() => 'BranchNesting($branch)';
}
