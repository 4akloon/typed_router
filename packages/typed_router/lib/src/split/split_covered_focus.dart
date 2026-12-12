import 'package:flutter/widgets.dart';
import 'package:typed_router/src/state/navigation_entry.dart';

/// Moves focus off the pages a split's stack covers when it narrows, as
/// pushing a page over a focused one does: Flutter never lays out a covered
/// page of a new navigator, and a field focused there would ask its caret's
/// place.
class SplitCoveredFocus {
  /// The release.
  const SplitCoveredFocus();

  /// Unfocuses the primary focus when it is on one of [covered]'s pages.
  void releaseIn(List<NavigationEntry> covered) {
    final focused = FocusManager.instance.primaryFocus;
    final focusedContext = focused?.context;
    if (focused == null || focusedContext == null) return;
    final pages = {
      for (final entry in covered) ?entry.screenKey.currentContext,
    };
    var isCovered = false;
    focusedContext.visitAncestorElements((ancestor) {
      isCovered = pages.contains(ancestor);
      return !isCovered;
    });
    if (isCovered) focused.unfocus();
  }
}
