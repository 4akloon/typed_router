// The README's recipe of a route that carries the anchors of its context,
// verbatim; readme_recipes_test.dart keeps the two the same.

import 'package:material_ui/material_ui.dart';

/// A [MaterialPageRoute] whose page reads the anchors above [context]
/// as its referrers.
Route<T> capturedPageRoute<T>(BuildContext context, WidgetBuilder builder) {
  final themes = InheritedTheme.capture(
    from: context,
    to: Navigator.of(context).context,
  );
  return MaterialPageRoute<T>(
    builder: (context) => themes.wrap(builder(context)),
  );
}
