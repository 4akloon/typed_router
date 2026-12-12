import 'package:flutter/widgets.dart';

/// Tells a column's navigator whether it is a middle column: neither the
/// split's first nor its deepest. A middle column's route does not take the
/// back gesture, and its back button closes it and the columns right of it.
class SplitColumnRole extends InheritedWidget {
  /// The role of the column navigator [child].
  const SplitColumnRole({
    required this.isMiddle,
    required super.child,
    super.key,
  });

  /// Whether the column is a middle one.
  final bool isMiddle;

  @override
  bool updateShouldNotify(SplitColumnRole oldWidget) =>
      oldWidget.isMiddle != isMiddle;
}
