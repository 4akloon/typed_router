import 'package:typed_router/src/tree/tree_node.dart';

/// The checks of a [ShellNode] and a [SplitShellNode] when the router is
/// built: each fails with an [ArgumentError] that says how to fix the tree.
class ShellValidation {
  /// The checks.
  const ShellValidation();

  /// Fails when [shell] has no children.
  void checkShell(ShellNode<Object?> shell) {
    if (shell.children.isEmpty) {
      throw ArgumentError.value(
        shell,
        'children',
        'A ShellNode has no children. Give it at least one node.',
      );
    }
  }

  /// Fails when [split] has no children.
  void checkSplit(SplitShellNode<Object?> split) {
    if (split.children.isEmpty) {
      throw ArgumentError.value(
        split,
        'children',
        'A SplitShellNode has no children. Give it at least one node.',
      );
    }
  }
}
