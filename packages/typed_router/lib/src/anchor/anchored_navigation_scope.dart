import 'package:flutter/widgets.dart';
import 'package:typed_router/src/anchor/anchored_navigation.dart';
import 'package:typed_router/src/anchor/anchored_router.dart';
import 'package:typed_router/src/router/typed_router.dart';

/// Holds a router's [AnchoredNavigation] for `TypedRouter.of`, next to the
/// `TypedRouterScope` the router's delegate puts up.
///
/// Internal: not exported; an app's own router in a `TypedRouterScope` has
/// none and comes back from `TypedRouter.of` as it is.
class AnchoredNavigationScope extends InheritedWidget {
  /// Holds [navigation] of [router] for the widgets below.
  const AnchoredNavigationScope({
    required this.router,
    required this.navigation,
    required super.child,
    super.key,
  });

  /// The router whose navigations [navigation] carries out.
  final TypedRouter router;

  /// The navigations of [router] that take the anchors of their call.
  final AnchoredNavigation navigation;

  /// [router] bound to [context] when the scope above [context] holds its
  /// navigation; [router] as it is otherwise. Adds no dependency.
  static TypedRouter boundAt(BuildContext context, TypedRouter router) =>
      switch (context
          .getInheritedWidgetOfExactType<AnchoredNavigationScope>()) {
        final scope? when identical(scope.router, router) => AnchoredRouter(
          router,
          scope.navigation,
          WeakReference(context),
        ),
        _ => router,
      };

  @override
  bool updateShouldNotify(AnchoredNavigationScope oldWidget) =>
      !identical(oldWidget.router, router) ||
      !identical(oldWidget.navigation, navigation);
}
