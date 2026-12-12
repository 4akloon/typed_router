import 'package:flutter/widgets.dart';
import 'package:typed_router/src/page/page_factory.dart';
import 'package:typed_router/src/page/page_request.dart';
import 'package:typed_router/src/result/pending_result.dart';
import 'package:typed_router/src/route/typed_route.dart';

/// The result side of a stack entry: the push awaiting it, if any, and the
/// result type its page was created with.
///
/// Shared by the entries one push awaits: one page with its route or
/// anchors got anew, or a page made anew (`NavigationEntry.renewed`);
/// internal: not exported.
class EntryResult {
  /// The result of a new entry; [pending] when a push awaits it.
  EntryResult(this._pending) : _pageType = _pending;

  /// The result of [fresh] shown in [replaced]'s page. A page of `Object?`
  /// stays one (a page of another type would not update it); a typed page
  /// takes [fresh]'s type, so only the same type updates it.
  EntryResult.inPlaceOf(EntryResult replaced, EntryResult fresh)
    : _pending = fresh._pending,
      _pageType = replaced._pageType == null ? null : fresh._pending;

  final PendingResult<Object?>? _pending;

  /// The push whose result type the page was created with; `null` for a
  /// page of `Object?` (a route opened by `go` or a redirect).
  final PendingResult<Object?>? _pageType;

  /// The page [factory] creates for [request]: typed with the result of the
  /// push that created it, so its route checks a popped result as
  /// `Navigator.push<T>`'s does; `Object?` otherwise.
  Page<Object?> pageFrom(PageFactory factory, PageRequest request) =>
      _pageType?.pageFrom(factory, request) ??
      factory.createPage<Object?>(request);

  /// Throws [ArgumentError] when the push awaiting [route]'s entry cannot
  /// take [result]. An entry nobody awaits takes anything and drops it.
  void check(TypedRoute<Object?> route, Object? result) {
    if (_pending case final pending? when !pending.accepts(result)) {
      throw pending.mismatch(route, result);
    }
  }

  /// Keeps [result] for the push, which completes when the entry leaves.
  void record(Object? result) => _pending?.record(result);

  /// Keeps a [result] the navigator popped [route]'s page with
  /// (`Navigator.pop(context, result)`). One of another type is reported
  /// through [FlutterError.reportError] and dropped: the navigator is in
  /// the middle of a pop and must not be interrupted.
  void offerNative(TypedRoute<Object?> route, Object? result) {
    if (_pending case final pending? when !pending.accepts(result)) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: pending.mismatch(route, result),
          library: 'typed_router',
          context: ErrorDescription('while Navigator.pop closed $route'),
        ),
      );
      return;
    }
    record(result);
  }

  /// Drops a result recorded for the push.
  void drop() => _pending?.drop();

  /// Whether leaving the entry completes [pendingResult].
  bool completes(PendingResult<Object?> pendingResult) =>
      identical(_pending, pendingResult);

  /// The entry left the state: completes the push awaiting it.
  void complete() => _pending?.complete();
}
