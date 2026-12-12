import 'package:flutter/widgets.dart';
import 'package:typed_router/src/anchor/captured_anchors.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/operation/forward_operations.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/router/root_navigator.dart';
import 'package:typed_router/src/transaction/build_phase_navigation.dart';

/// The navigations that open a page, with the anchors of their call: what
/// `TypedRouter.go`, `push`, `replace`, `pushReplacement` and
/// `pushAndRemoveUntil` do, for the router and for its bound views.
///
/// Asked for while widgets build, a navigation applies after the frame
/// with the anchors captured at the call.
class AnchoredNavigation {
  /// Creates the navigations of [_operations], held by [_buildPhase] while
  /// widgets build; anchors are captured up to [_rootNavigator].
  AnchoredNavigation(this._operations, this._buildPhase, this._rootNavigator);

  final ForwardOperations _operations;
  final BuildPhaseNavigation _buildPhase;
  final RootNavigator _rootNavigator;

  /// The anchors above [context] up to the root navigator; none without a
  /// context, or when it is no longer mounted.
  CapturedAnchors capturedAt(BuildContext? context) => context == null
      ? CapturedAnchors.none
      : CapturedAnchors.from(context, until: _rootNavigator.current?.context);

  /// `TypedRouter.go` whose new top page gets [anchors].
  void go(TypedRoute<Object?> route, CapturedAnchors anchors) =>
      _buildPhase.run(NavigationKind.go, () => _operations.go(route, anchors));

  /// `TypedRouter.push` whose page gets [anchors].
  Future<T?> push<T>(TypedRoute<T> route, CapturedAnchors anchors) =>
      _buildPhase.runAwaited(
        NavigationKind.push,
        () => _operations.push(route, anchors),
      );

  /// `TypedRouter.replace` whose page gets [anchors].
  Future<T?> replace<T>(TypedRoute<T> route, CapturedAnchors anchors) =>
      _buildPhase.runAwaited(
        NavigationKind.replace,
        () => _operations.replace(route, anchors),
      );

  /// `TypedRouter.pushReplacement` whose page gets [anchors].
  Future<T?> pushReplacement<T>(TypedRoute<T> route, CapturedAnchors anchors) =>
      _buildPhase.runAwaited(
        NavigationKind.pushReplacement,
        () => _operations.pushReplacement(route, anchors),
      );

  /// `TypedRouter.pushAndRemoveUntil` whose page gets [anchors].
  Future<T?> pushAndRemoveUntil<T>(
    TypedRoute<T> route,
    bool Function(TypedRoute<Object?> route) predicate,
    CapturedAnchors anchors,
  ) => _buildPhase.runAwaited(
    NavigationKind.pushAndRemoveUntil,
    () => _operations.pushAndRemoveUntil(route, predicate, anchors),
  );
}
