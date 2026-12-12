import 'package:flutter/widgets.dart';
import 'package:typed_router/src/router/typed_router_state_scope.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// The state a route's screen reads with `TypedRouterState.of`: the router's
/// current state while [entry] is in it (on screen, under other pages, in a
/// branch not shown), and the last state that held it once it left, while
/// its page animates out, as go_router keeps a route's `GoRouterState`.
class PageStateScope extends StatefulWidget {
  /// Creates the scope of [entry]'s page around [child].
  const PageStateScope({required this.entry, required this.child, super.key});

  /// The entry shown by the page.
  final NavigationEntry entry;

  /// The screen.
  final Widget child;

  @override
  State<PageStateScope> createState() => _PageStateScopeState();
}

class _PageStateScopeState extends State<PageStateScope> {
  TypedRouterState? _lastHolding;

  @override
  Widget build(BuildContext context) {
    final current = context
        .dependOnInheritedWidgetOfExactType<TypedRouterStateScope>()
        ?.state;
    if (current == null) return widget.child;
    if (current.allEntries.any(widget.entry.continues)) _lastHolding = current;
    return TypedRouterStateScope(
      state: _lastHolding ?? current,
      child: widget.child,
    );
  }
}
