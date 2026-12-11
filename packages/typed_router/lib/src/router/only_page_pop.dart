import 'package:flutter/widgets.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/renewed_page.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// A navigator removed its only page by itself (`Navigator.pop` on the
/// only root page, on the root of a branch whose tabs are the only page,
/// or on such a tabs page): an error of the app, as with `Navigator` and
/// go_router, which fail an assertion. Debug reports it; the page stays,
/// made anew, so the navigator is never empty and the state never lies.
class OnlyPagePop {
  /// Creates the handling, renewing pages with [_renewedPage].
  const OnlyPagePop([this._renewedPage = const RenewedPage()]);

  final RenewedPage _renewedPage;

  /// Reports the removal of [page], whose entries are [left], in debug and
  /// returns [state] with the same routes, the page made anew.
  TypedRouterState keep(
    TypedRouterState state,
    Page<Object?> page,
    List<NavigationEntry> left,
  ) {
    assert(() {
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
    return _renewedPage.renewing(state, page.key, left);
  }

  String _named(Page<Object?> page) =>
      page.name == null ? '' : ' "${page.name}"';
}
