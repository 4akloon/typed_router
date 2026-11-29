import 'package:flutter/widgets.dart';
import 'package:typed_router/src/split/split_column.dart';

/// The frame of a split without a builder: a row where every column but
/// the last takes `1 / maximumColumns` of the width and the last the rest;
/// one column takes it all.
class SplitDefaultLayout extends StatelessWidget {
  /// The default frame of [columns], out of [maximumColumns].
  const SplitDefaultLayout({
    required this.columns,
    required this.maximumColumns,
    super.key,
  });

  /// The columns on screen, left to right.
  final List<SplitColumn> columns;

  /// How many columns fit.
  final int maximumColumns;

  @override
  Widget build(BuildContext context) {
    final lastFlex = maximumColumns - (columns.length - 1);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, column) in columns.indexed)
          Expanded(
            flex: index == columns.length - 1 && lastFlex > 1 ? lastFlex : 1,
            child: column.child,
          ),
      ],
    );
  }
}
