import 'package:flutter/widgets.dart';

/// Tells [record] the route that shows [child] whenever that route changes,
/// so the router can read it later without looking up the tree: a frame may
/// be moving or removing the subtree when it asks.
class PageRouteRecord extends StatefulWidget {
  /// Records the route of [child] with [record].
  const PageRouteRecord({
    required this.record,
    required this.child,
    super.key,
  });

  /// Receives the route above, `null` outside a route.
  final void Function(ModalRoute<Object?>? route) record;

  /// The subtree whose route is recorded.
  final Widget child;

  @override
  State<PageRouteRecord> createState() => _PageRouteRecordState();
}

class _PageRouteRecordState extends State<PageRouteRecord> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.record(ModalRoute.of(context));
  }

  @override
  void didUpdateWidget(PageRouteRecord oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.record != widget.record) {
      widget.record(ModalRoute.of(context));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
