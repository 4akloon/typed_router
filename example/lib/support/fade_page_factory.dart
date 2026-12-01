import 'package:flutter/widgets.dart';
import 'package:typed_router/typed_router.dart';

/// A page factory of the app's own: screens fade in instead of sliding.
class FadePageFactory implements PageFactory {
  const FadePageFactory();

  @override
  Page<T> createPage<T>(PageRequest request) =>
      _FadePage<T>(key: request.key, name: request.name, child: request.child);
}

/// A page that fades its [child] in and out.
class _FadePage<T> extends Page<T> {
  const _FadePage({required this.child, super.key, super.name});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => _FadeRoute<T>(this);
}

/// Shows the child of the page it holds now, not the one it was created
/// with: the router updates pages in place (see `PageFactory`).
class _FadeRoute<T> extends PageRoute<T> {
  _FadeRoute(_FadePage<T> page) : super(settings: page);

  _FadePage<T> get _page => settings as _FadePage<T>;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 400);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _page.child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(opacity: animation, child: child);
}
