import 'package:flutter/widgets.dart';
import 'package:typed_router/src/observer/router_observers.dart';
import 'package:typed_router/src/observer/router_warning.dart';
import 'package:typed_router/src/router/only_page_replacement.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/renewed_page.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/navigation_controller.dart';

/// A navigator removed its only page by itself (`Navigator.pop` on the
/// only root page, on the root of a branch whose tabs are the only page,
/// or on such a tabs page; or `Navigator.pushReplacement` of it with a
/// route without a page): an error of the app, as with `Navigator` and
/// go_router, which fail an assertion. Debug reports it, naming a
/// replacement as one, to [_observers] too; the page stays, made anew, so
/// the navigator is never empty and the state never lies, and a replacing
/// route is closed ([OnlyPageReplacement]). For the app the pop did not
/// happen: the push awaiting the page keeps waiting, without the popped
/// result.
class OnlyPagePop {
  /// Creates the handling, committing through [_controller], warning
  /// [_observers], closing a replacing route with [_replacement] and
  /// renewing pages with [_renewedPage].
  const OnlyPagePop(
    this._controller,
    this._observers,
    this._replacement, [
    this._renewedPage = const RenewedPage(),
  ]);

  final NavigationController _controller;
  final RouterObservers _observers;
  final OnlyPageReplacement _replacement;
  final RenewedPage _renewedPage;

  /// Commits [state] with the same routes, the page [page] (whose entries
  /// are [left]) made anew; then reports the removal in debug, so an
  /// observer that navigates starts from the kept page.
  void keep(
    TypedRouterState state,
    Page<Object?> page,
    List<NavigationEntry> left,
  ) {
    for (final entry in left) {
      entry.dropResult();
    }
    final replacing = _replacement.replacing(page, state.entries.last);
    _controller.applyExternalChange(
      _renewedPage.renewing(state, page.key, left),
    );
    if (replacing != null) _replacement.closeAfterFrame(replacing);
    assert(() {
      _observers.didWarn(LastPagePopWarning(state.top));
      FlutterError.reportError(
        replacing == null ? _popDetails(page) : _replacementDetails(page),
      );
      return true;
    }(), 'Only reported in debug; the page stays either way.');
  }

  FlutterErrorDetails _popDetails(Page<Object?> page) => FlutterErrorDetails(
    exception: FlutterError(
      'A navigator removed its only page${_named(page)} by itself '
      '(Navigator.pop on it): the router would have no page left.\n'
      'The page stays, made anew. Use Navigator.maybePop, or check '
      'Navigator.canPop first.',
    ),
    library: 'typed_router',
    context: ErrorDescription('while a navigator popped its only page'),
  );

  FlutterErrorDetails _replacementDetails(Page<Object?> page) =>
      FlutterErrorDetails(
        exception: FlutterError(
          'A navigator replaced its only page${_named(page)} with a route '
          'without a page (Navigator.pushReplacement or Navigator.replace '
          'on it): the router would have no page left.\nThe page stays, '
          'made anew, and the new route is closed. Push the route over the '
          'page instead, or navigate with the router.',
        ),
        library: 'typed_router',
        context: ErrorDescription('while a navigator replaced its only page'),
      );

  String _named(Page<Object?> page) =>
      page.name == null ? '' : ' "${page.name}"';
}
