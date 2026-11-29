import 'package:flutter/widgets.dart';
import 'package:typed_router/src/split/split_column.dart';
import 'package:typed_router/src/split/split_column_role.dart';
import 'package:typed_router/src/split/split_window.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/tree/tree_node.dart';

/// A split side by side: the app's frame of the columns on screen (each
/// route's column its own navigator, the top's placeholder after it), and
/// the navigators of the columns off screen kept alive offstage.
class SplitColumnsView extends StatelessWidget {
  /// The columns of [window] of [node]; [heads] start every column.
  const SplitColumnsView({
    required this.node,
    required this.state,
    required this.window,
    required this.heads,
    required this.columnNavigatorOf,
    required this.placeholderOf,
    super.key,
  });

  /// The split.
  final SplitShellNode<Object?> node;

  /// The state the split shows.
  final TypedRouterState state;

  /// The columns on screen.
  final SplitWindow window;

  /// The first entry of every column.
  final List<NavigationEntry> heads;

  /// The navigator of the column [head] starts.
  final Widget Function(NavigationEntry head, {required bool isActive})
  columnNavigatorOf;

  /// The placeholder of an entry's level.
  final Widget Function(NavigationEntry entry) placeholderOf;

  @override
  Widget build(BuildContext context) {
    final onScreen = {
      for (final item in window.visible)
        if (item
            case ScreenColumnItem(:final entry) ||
                LevelColumnItem(:final entry))
          entry,
    };
    final columns = [
      for (final item in window.visible)
        switch (item) {
          ScreenColumnItem(:final entry) ||
          LevelColumnItem(:final entry) => RouteColumn(
            route: entry.route,
            child: SplitColumnRole(
              isMiddle:
                  !identical(item, window.navigatorColumn) &&
                  !identical(entry, heads.first),
              child: columnNavigatorOf(entry, isActive: true),
            ),
          ),
          PlaceholderColumnItem(:final entry) => PlaceholderColumn(
            route: entry.route,
            child: placeholderOf(entry),
          ),
        },
    ];
    return Stack(
      fit: StackFit.expand,
      children: [
        node.frameFor(context, state, columns, window.maximumColumns),
        for (final head in heads)
          if (!onScreen.contains(head))
            Offstage(
              child: TickerMode(
                enabled: false,
                child: columnNavigatorOf(head, isActive: false),
              ),
            ),
      ],
    );
  }
}
