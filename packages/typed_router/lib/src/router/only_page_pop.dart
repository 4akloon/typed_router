import 'package:flutter/widgets.dart';
import 'package:typed_router/src/observer/router_observers.dart';
import 'package:typed_router/src/observer/router_warning.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/renewed_page.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/navigation_controller.dart';

/// A navigator removed its only page by itself (`Navigator.pop` on the
/// only root page, on the root of a branch whose tabs are the only page,
/// or on such a tabs page): an error of the app, as with `Navigator` and
/// go_router, which fail an assertion. Debug reports it, to [_observers]
/// too; the page stays, made anew, so the navigator is never empty and the
/// state never lies. For the app the pop did not happen: the push awaiting
/// the page keeps waiting, without the popped result.
class OnlyPagePop {
  /// Creates the handling, committing through [_controller], warning
  /// [_observers] and renewing pages with [_renewedPage].
  const OnlyPagePop(
    this._controller,
    this._observers, [
    this._renewedPage = const RenewedPage(),
  ]);

  final NavigationController _controller;
  final RouterObservers _observers;
  final RenewedPage _renewedPage;

  /// Commits [state] with the same routes, the page [page] (whose entries
  /// are [left]) made anew; then reports the pop in debug, so an observer
  /// that navigates starts from the kept page.
  void keep(
    TypedRouterState state,
    Page<Object?> page,
    List<NavigationEntry> left,
  ) {
    for (final entry in left) {
      entry.dropResult();
    }
    _controller.applyExternalChange(
      _renewedPage.renewing(state, page.key, left),
    );
    assert(() {
      _observers.didWarn(LastPagePopWarning(state.top));
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: FlutterError(
            'A navigator removed its only page${_named(page)} by itself '
            '(Navigator.pop on it): the router would have no page left.\n'
            'The page stays, made anew. Use Navigator.maybePop, or check '
            'Navigator.canPop first.',
          ),
          library: 'typed_router',
          context: ErrorDescription('while a navigator popped its only page'),
        ),
      );
      return true;
    }(), 'Only reported in debug; the page stays either way.');
  }

  String _named(Page<Object?> page) =>
      page.name == null ? '' : ' "${page.name}"';
}
