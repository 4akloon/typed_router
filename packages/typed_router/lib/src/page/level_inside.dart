import 'package:flutter/widgets.dart';
import 'package:typed_router/src/router/current_navigators.dart';
import 'package:typed_router/src/state/shell_level.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// What is inside a level's page (a shell's or a tabs instance's) for back: the
/// current navigators of the level and of the levels inside it, toward the top
/// entry of the state.
class LevelInside {
  /// Creates the view of [_level] in [_state]; [_currentNavigators] finds
  /// the navigators.
  const LevelInside(this._level, this._state, this._currentNavigators);

  final ShellLevel _level;
  final TypedRouterState _state;
  final CurrentNavigators _currentNavigators;

  /// Whether back inside is handled there, as Flutter's
  /// `NavigatorPopHandler` counts it: a navigator inside can pop, or the
  /// route on top of one refuses (an app's `PopScope(canPop: false)`), as
  /// the navigators hold it now.
  bool canHandlePop() {
    final levels = _currentNavigators.levelsInsideDeepestFirst(_level, _state);
    if (levels.isEmpty) return false;
    final canPopInside = levels.any(
      (level) => level.navigatorIn(_state)?.canPop() ?? false,
    );
    if (canPopInside) return true;
    return _routesOnTop(
      levels,
    ).any((disposition) => disposition == RoutePopDisposition.doNotPop);
  }

  /// Gives back to the navigators inside, the deepest first, as the system
  /// back button does: the first that does not bubble it up takes it.
  Future<void> maybePop() async {
    final navigators = _currentNavigators.insideDeepestFirst(_level, _state);
    for (final navigator in navigators) {
      if (await navigator.maybePop()) return;
    }
  }

  /// How the route on top of each navigator of [deepestFirst] answers a
  /// pop: the top entry's page in the deepest, then the pages holding the
  /// deeper navigators. The level's own page is not asked: it is the one
  /// asking. Read from the routes the pages last showed in, not by looking
  /// up the tree: a frame may be moving or removing those navigators.
  Iterable<RoutePopDisposition?> _routesOnTop(List<ShellLevel> deepestFirst) =>
      [
        _state.entries.last.page.popDisposition,
        for (final level in deepestFirst.take(deepestFirst.length - 1))
          level.pagePopDisposition,
      ];
}
