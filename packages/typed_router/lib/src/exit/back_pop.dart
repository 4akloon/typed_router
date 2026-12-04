import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/operation/stack_operations.dart';

/// Back on a page whose node has `onExit`, once nothing on the page refuses
/// it: pops the top page through the operations, which ask `onExit` as the
/// router's `pop` does.
///
/// The state changes at once and the navigator follows in the next frame,
/// not through the navigator at once as the router's `pop`: the navigator is
/// still telling the page's pop entries about the refused pop, and a pop in
/// the middle of that would tell the page's own `PopScope` about it out of
/// order.
class BackPop {
  /// Creates the pop through the operations [_operations] gives, which exist
  /// only after the pages that hold this pop.
  BackPop(this._operations);

  final StackOperations Function() _operations;

  /// Pops the top page with [result].
  void pop(Object? result) =>
      _operations().pop(result, kind: NavigationKind.back);
}
