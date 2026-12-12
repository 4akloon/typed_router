import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:typed_router/src/split/split_column.dart';
import 'package:typed_router/src/split/split_columns_view.dart';
import 'package:typed_router/src/split/split_covered_focus.dart';
import 'package:typed_router/src/split/split_stack_slot.dart';
import 'package:typed_router/src/split/split_window.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/shell_level.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/pageless_routes.dart';
import 'package:typed_router/src/tree/tree_node.dart';

/// The content of a split's page: from the split's own size during layout,
/// its stack navigator, or its columns, each a navigator of its own. A
/// change of form waits a frame while the old navigators' pageless routes
/// close with `null` (spec 030, decision 14).
class SplitFrame extends StatefulWidget {
  /// The frame of [node]'s [level] over the columns [items].
  const SplitFrame({
    required this.node,
    required this.level,
    required this.state,
    required this.stackNavigator,
    required this.items,
    required this.heads,
    required this.columnKeyOf,
    required this.columnNavigatorOf,
    required this.placeholderOf,
    required this.contentOf,
    required this.pagelessRoutes,
    super.key,
  });

  /// The split.
  final SplitShellNode<Object?> node;

  /// The split's level, whose own navigator is the stack's.
  final ShellLevel level;

  /// The state the split shows.
  final TypedRouterState state;

  /// The split's stack navigator, for a narrow box.
  final Widget stackNavigator;

  /// The columns the split could show.
  final List<SplitColumnItem> items;

  /// The first entry of every column, on screen or not.
  final List<NavigationEntry> heads;

  /// The key of the navigator of the column [head] starts.
  final GlobalKey<NavigatorState> Function(NavigationEntry head) columnKeyOf;

  /// The navigator of the column [head] starts, on screen when [isActive].
  final Widget Function(NavigationEntry head, {required bool isActive})
  columnNavigatorOf;

  /// The placeholder of an entry's level.
  final Widget Function(NavigationEntry entry) placeholderOf;

  /// The content of an entry's page, under its screen key.
  final Widget Function(NavigationEntry entry) contentOf;

  /// The routes without a page of the split's navigators.
  final PagelessRoutes pagelessRoutes;

  @override
  State<SplitFrame> createState() => _SplitFrameState();
}

class _SplitFrameState extends State<SplitFrame> {
  final SplitCoveredFocus _coveredFocus = const SplitCoveredFocus();
  int? _shownColumns;
  bool _isClosing = false;
  List<NavigationEntry> _parked = const [];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final window = SplitWindow(
        widget.items,
        maximumColumns: _columnsOnScreen(
          widget.node.columnsAt(constraints.biggest),
        ),
      );
      if (window.isSideBySide) {
        return SplitColumnsView(
          node: widget.node,
          state: widget.state,
          window: window,
          heads: widget.heads,
          columnNavigatorOf: widget.columnNavigatorOf,
          placeholderOf: widget.placeholderOf,
        );
      }
      final stack = RouteColumn(
        route: window.navigatorColumn.route,
        child: SplitParking(entries: _parked, child: widget.stackNavigator),
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          widget.node.frameFor(context, widget.state, [stack], 1),
          Offstage(
            child: Stack(
              children: [for (final entry in _parked) widget.contentOf(entry)],
            ),
          ),
        ],
      );
    },
  );

  /// The columns of the form on screen: [wanted], or the old form a frame
  /// longer while its pageless routes close.
  int _columnsOnScreen(int wanted) {
    final shown = _shownColumns;
    final isSameForm = shown != null && (shown >= 2) == (wanted >= 2);
    if (shown == null ||
        isSameForm ||
        !_navigators(shown).any(widget.pagelessRoutes.anyIn)) {
      if (shown != null && shown >= 2 && wanted < 2) _park();
      return _shownColumns = wanted;
    }
    if (!_isClosing) {
      _isClosing = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _navigators(shown).forEach(widget.pagelessRoutes.closeIn);
        _isClosing = false;
        // With nothing pageless left, the next layout switches the form.
        if (mounted) setState(() {});
      });
    }
    return shown;
  }

  /// Parks the content of the stack's pages under the top for a frame
  /// ([SplitParking]).
  void _park() {
    _parked = SplitWindow(widget.items, maximumColumns: 1).covered;
    if (_parked.isEmpty) return;
    _coveredFocus.releaseIn(_parked);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _parked = const []);
    });
  }

  /// The navigators of the form with [columns] columns.
  Iterable<NavigatorState> _navigators(int columns) => columns >= 2
      ? [
          for (final head in widget.heads)
            ?widget.columnKeyOf(head).currentState,
        ]
      : [?widget.level.navigatorKey.currentState];
}
