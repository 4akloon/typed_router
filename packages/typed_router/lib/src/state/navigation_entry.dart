import 'package:flutter/widgets.dart';
import 'package:typed_router/src/page/page_factory.dart';
import 'package:typed_router/src/page/page_request.dart';
import 'package:typed_router/src/result/pending_result.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/entry_continuity.dart';
import 'package:typed_router/src/state/page_identity.dart';
import 'package:typed_router/src/state/shell_level.dart';

/// One page on a stack: a route together with the identity of its page,
/// and the push waiting for its result, if any.
///
/// Compared by identity, not by value (no `==`): two entries holding equal
/// routes are different pages; whether one entry continues another is
/// [continues].
///
/// Internal: not exported.
class NavigationEntry {
  /// Creates an entry for [route] inside [levels] (outer first);
  /// `pendingResult` when a push awaits it.
  NavigationEntry(
    this.route, {
    List<ShellLevel> levels = const [],
    this._pendingResult,
  }) : levels = List.unmodifiable(levels),
       _pageType = _pendingResult,
       page = PageIdentity(),
       continuity = EntryContinuity();

  /// [fresh] shown in [replaced]'s page: the same page and screen keys, so the
  /// navigator updates that page in place. A page of `Object?` stays one (a
  /// page of another type would not update it); a typed page takes
  /// [fresh]'s type, so only the same type updates it.
  NavigationEntry.inPlaceOf(NavigationEntry replaced, NavigationEntry fresh)
    : route = fresh.route,
      levels = fresh.levels,
      _pendingResult = fresh._pendingResult,
      _pageType = replaced._pageType == null ? null : fresh._pendingResult,
      page = replaced.page,
      continuity = EntryContinuity();

  /// [entry] holding [route], a value equal to its route: the same page, the
  /// same push awaiting it, the same entry for whoever asks whether it left
  /// ([continuity]). What `go` keeps of an entry whose route it got anew.
  NavigationEntry.withRoute(
    NavigationEntry entry,
    this.route,
  ) : levels = entry.levels,
      _pendingResult = entry._pendingResult,
      _pageType = entry._pageType,
      page = entry.page,
      continuity = entry.continuity;

  /// The route shown by this page.
  final TypedRoute<Object?> route;

  /// What stays the same while this entry stays on a stack: shared by an
  /// entry that only got its route anew ([NavigationEntry.withRoute]).
  final EntryContinuity continuity;

  /// Whether [other] is this entry, with its route got anew or not.
  bool continues(NavigationEntry other) =>
      identical(continuity, other.continuity);

  /// The identity of this entry's page: its key and its screen's key.
  final PageIdentity page;

  /// Keys the screen of this page, so the page of a level can ask how the route
  /// on top answers a pop.
  GlobalKey get screenKey => page.screenKey;

  /// The levels of navigators this page stands in (shell instances, branches of
  /// tabs), from the outer one in; empty for a page of the root navigator.
  final List<ShellLevel> levels;

  /// The branches of tabs this page stands in, from the outer one in.
  Iterable<BranchEntry> get branches => levels.whereType<BranchEntry>();

  /// Whether this page stands in [level].
  bool isIn(ShellLevel level) => levels.contains(level);

  /// The branch of [tabs] this page stands in, or `null`.
  BranchEntry? branchOf(TabsEntry tabs) =>
      branches.where((branch) => identical(branch.tabs, tabs)).firstOrNull;

  /// Whether this page stands in a branch of [tabs].
  bool standsIn(TabsEntry tabs) => branchOf(tabs) != null;

  /// This page's levels outside [tabs], then [branchType] of [tabs]: where
  /// a page of that branch stands.
  List<ShellLevel> levelsIn(TabsEntry tabs, Type branchType) {
    final current = branchOf(tabs);
    return [
      ...levels.takeWhile((level) => level != current),
      tabs.branch(branchType),
    ];
  }

  final PendingResult<Object?>? _pendingResult;

  /// The push whose result type the page was created with; `null` for a
  /// page of `Object?` (a route opened by `go` or a redirect).
  final PendingResult<Object?>? _pageType;

  /// The page [factory] creates for [request]: typed with the result of the
  /// push that created it, so its route checks a popped result as
  /// `Navigator.push<T>`'s does; `Object?` otherwise.
  Page<Object?> pageFrom(PageFactory factory, PageRequest request) =>
      _pageType?.pageFrom(factory, request) ??
      factory.createPage<Object?>(request);

  /// Throws [ArgumentError] when the push awaiting this entry cannot take
  /// [result]. An entry nobody awaits takes anything and drops it.
  void checkResult(Object? result) {
    if (_pendingResult case final pending? when !pending.accepts(result)) {
      throw pending.mismatch(route, result);
    }
  }

  /// Keeps [result] for the push, which completes when the entry leaves.
  void recordResult(Object? result) => _pendingResult?.record(result);

  /// Keeps a [result] the navigator popped this page with
  /// (`Navigator.pop(context, result)`). One of another type is reported
  /// through [FlutterError.reportError] and dropped: the navigator is in
  /// the middle of a pop and must not be interrupted.
  void offerNativeResult(Object? result) {
    if (_pendingResult case final pending? when !pending.accepts(result)) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: pending.mismatch(route, result),
          library: 'typed_router',
          context: ErrorDescription('while Navigator.pop closed $route'),
        ),
      );
      return;
    }
    recordResult(result);
  }

  /// Whether leaving this entry completes [pendingResult]: the push that
  /// created it awaits this entry.
  bool completes(PendingResult<Object?> pendingResult) =>
      identical(_pendingResult, pendingResult);

  /// The entry left the state: completes the push awaiting it.
  void leave() => _pendingResult?.complete();

  @override
  String toString() => 'NavigationEntry($route)';
}
