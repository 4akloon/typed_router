import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:typed_router/src/router/typed_router.dart';
import 'package:typed_router/src/split/split_column_role.dart';
import 'package:typed_router/src/state/navigation_entry.dart';

/// The gate of a column's route page. In a middle column it keeps the back
/// gesture to the deepest column, as one owner of the gesture, and turns a
/// `maybePop` (the column's back button) the page's own `PopScope` lets
/// through into closing the column and every column right of it, with the
/// result for the column's push, as `ExitPopEntry` does for `onExit`.
class SplitColumnGate extends StatefulWidget {
  /// The gate of [entry]'s column page around [child].
  const SplitColumnGate({required this.entry, required this.child, super.key});

  /// The column's entry.
  final NavigationEntry entry;

  /// The page's content.
  final Widget child;

  @override
  State<SplitColumnGate> createState() => _SplitColumnGateState();
}

class _SplitColumnGateState extends State<SplitColumnGate> {
  late final _ColumnPopEntry _entry = _ColumnPopEntry(this);
  ModalRoute<Object?>? _route;
  TypedRouter? _router;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _router = TypedRouter.of(context);
    _entry.isMiddle =
        context
            .dependOnInheritedWidgetOfExactType<SplitColumnRole>()
            ?.isMiddle ??
        false;
    final route = ModalRoute.of(context);
    if (route == _route) return;
    _route?.unregisterPopEntry(_entry);
    _route = route;
    route?.registerPopEntry(_entry);
  }

  /// Closes the column and every column right of it.
  void _close(Object? result) {
    final router = _router;
    if (router == null) return;
    final entries = router.state.entries;
    final index = entries.indexWhere(
      (entry) => identical(entry.page, widget.entry.page),
    );
    if (index < 1) return;
    widget.entry.offerNativeResult(result);
    final below = entries[index - 1].route;
    router.popUntil((route) => identical(route, below));
  }

  @override
  void dispose() {
    _route?.unregisterPopEntry(_entry);
    _entry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _ColumnPopEntry extends PopEntry<Object?> {
  _ColumnPopEntry(this._gate);

  final _SplitColumnGateState _gate;
  final _ColumnCanPop _canPop = _ColumnCanPop();

  set isMiddle(bool isMiddle) => _canPop.isMiddle = isMiddle;

  @override
  ValueListenable<bool> get canPopNotifier => _canPop;

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {
    if (didPop || _canPop.value) return;
    // A refusal while this entry lets the pop through is the page's own.
    final disposition = _canPop.whileLettingThrough(
      () => ModalRoute.popDispositionOf(_gate.context),
    );
    if (disposition == RoutePopDisposition.doNotPop) return;
    _gate._close(result);
  }

  void dispose() => _canPop.dispose();
}

/// Lets a pop through unless the column is a middle one; tells the route
/// only when that changes, not while it lets a pop through for a moment.
class _ColumnCanPop extends ChangeNotifier implements ValueListenable<bool> {
  bool _isMiddle = false;
  bool _isLettingThrough = false;

  set isMiddle(bool isMiddle) {
    if (isMiddle == _isMiddle) return;
    _isMiddle = isMiddle;
    notifyListeners();
  }

  @override
  bool get value => !_isMiddle || _isLettingThrough;

  T whileLettingThrough<T>(T Function() read) {
    _isLettingThrough = true;
    try {
      return read();
    } finally {
      _isLettingThrough = false;
    }
  }
}
