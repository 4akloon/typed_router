import 'package:flutter/widgets.dart';
import 'package:typed_router/src/redirect/redirect_check.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/tree/nesting.dart';
import 'package:typed_router/src/tree/route_tree.dart';

/// The router's own redirect: the route to go to instead of [target], or
/// `null` to let the navigation through.
typedef RouterRedirect =
    TypedRoute<Object?>? Function(
      BuildContext context,
      TypedRouterState target,
    );

/// Finds where one target is redirected: the router's redirect first, then the
/// shells and nodes of every checked route from the top of the tree down; the
/// first redirect that names another route wins.
class RedirectResolver {
  /// Creates a resolver over [tree] with the router's optional redirect.
  RedirectResolver({required this._tree, required this._routerRedirect});

  final RouteTree _tree;
  final RouterRedirect? _routerRedirect;

  /// The route [target] is redirected to, or `null`. A redirect that
  /// returns the route it checked, or the target's top route, lets it
  /// through, like `null`: a node's redirect its own route, at any depth;
  /// the router's, a shell's or tabs' redirect, which check no route of
  /// their own, the target's top route.
  TypedRoute<Object?>? redirectOf(
    BuildContext context,
    TypedRouterState target,
    RedirectCheck check,
  ) {
    for (final (:redirected, :checked) in _redirects(context, target, check)) {
      if (redirected != null &&
          redirected != checked &&
          redirected != target.top) {
        return redirected;
      }
    }
    return null;
  }

  Iterable<({TypedRoute<Object?>? redirected, TypedRoute<Object?> checked})>
  _redirects(
    BuildContext context,
    TypedRouterState target,
    RedirectCheck check,
  ) sync* {
    if (_routerRedirect case final routerRedirect?) {
      yield (redirected: routerRedirect(context, target), checked: target.top);
    }
    for (final checked in check.routesToCheck(target)) {
      final enteredLevels = <Nesting>{};
      for (final route in _tree.chainTo(checked)) {
        // A shell's or tabs' redirect runs once per chain, before the first
        // route inside it.
        for (final level in _tree.guardingNestingsOf(route)) {
          if (enteredLevels.add(level)) {
            yield (
              redirected: level.redirectFor(context, target),
              checked: target.top,
            );
          }
        }
        yield (
          redirected: _tree.nodeFor(route).redirectFor(context, route, target),
          checked: route,
        );
      }
    }
  }
}
