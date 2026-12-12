import 'package:flutter/widgets.dart';
import 'package:typed_router/src/state/shell_level.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// The navigators the system back button goes to, deepest first, as go_router's
/// `_findCurrentNavigators`.
///
/// Starts at the root and follows the levels (shells, branches) of the top
/// entry inward; stops at a level whose page is not current (a dialog or
/// another page above it), so back reaches that first.
class CurrentNavigators {
  /// Creates the lookup.
  const CurrentNavigators();

  /// The current navigators for [state] under [root], the deepest first.
  List<NavigatorState> deepestFirst(
    NavigatorState root,
    TypedRouterState state,
  ) => [
    root,
    for (final level in _currentOutermostFirst(state.topLevels, state))
      ?level.navigatorIn(state),
  ].reversed.toList();

  /// The current navigators of [level] and of the levels inside it, the deepest
  /// first; none when the top entry of [state] is not in [level] or the page
  /// holding [level] is not current.
  List<NavigatorState> insideDeepestFirst(
    ShellLevel level,
    TypedRouterState state,
  ) => [
    for (final current in levelsInsideDeepestFirst(level, state))
      ?current.navigatorIn(state),
  ];

  /// The levels of [insideDeepestFirst]'s navigators, the deepest first.
  List<ShellLevel> levelsInsideDeepestFirst(
    ShellLevel level,
    TypedRouterState state,
  ) {
    final levels = state.topLevels;
    final index = levels.indexOf(level);
    if (index < 0) return const [];
    return _currentOutermostFirst(
      levels.sublist(index),
      state,
    ).reversed.toList();
  }

  /// The levels with a mounted navigator, outer first, up to the first
  /// whose page is not current.
  List<ShellLevel> _currentOutermostFirst(
    List<ShellLevel> levels,
    TypedRouterState state,
  ) => [
    ...levels.takeWhile(
      (level) => level.navigatorIn(state) != null && level.isPageCurrent,
    ),
  ];
}
