import 'package:flutter/foundation.dart';
import 'package:typed_router/src/observer/navigation_change.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/observer/router_observers.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/change_announcement.dart';
import 'package:typed_router/src/transaction/entry_lifecycle.dart';
import 'package:typed_router/src/transaction/frame_phase.dart';
import 'package:typed_router/src/transaction/left_entries.dart';
import 'package:typed_router/src/transaction/navigation_step.dart';
import 'package:typed_router/src/transaction/navigation_steps.dart';
import 'package:typed_router/src/transaction/transaction_outcome.dart';

/// The single owner of the committed [TypedRouterState].
///
/// Accepts navigation candidates and changes made outside the router and
/// commits them synchronously; a real change is told through
/// [ChangeAnnouncement]. The steps run in [NavigationSteps].
class NavigationController extends ChangeNotifier {
  /// Creates a controller at [initialState], without a notification;
  /// [framePhase] tells when the frame that changed it while building ends;
  /// [observers] hear every change and every failed step.
  NavigationController({
    required TypedRouterState initialState,
    required this._framePhase,
    this._entryLifecycle = const EntryLifecycle.ignoring(),
    this._observers = const RouterObservers([]),
  }) : _state = initialState,
       _steps = NavigationSteps(_observers);

  final NavigationSteps _steps;
  final LeftEntries _leftEntries = const LeftEntries();
  final FramePhase _framePhase;
  final RouterObservers _observers;
  late final ChangeAnnouncement _announcement = ChangeAnnouncement(
    _framePhase,
    _observers,
    notifyListeners,
  );
  NavigationKind? _externalKind;
  final EntryLifecycle _entryLifecycle;
  TypedRouterState _state;
  bool _isDisposed = false;

  /// The committed state.
  TypedRouterState get state => _state;

  /// Whether [dispose] was called.
  bool get isDisposed => _isDisposed;

  /// Runs [candidate] through the [steps] of this navigation by [kind] and
  /// commits the result before returning.
  ///
  /// A step that throws is reported and the state stays; in debug, a step
  /// that navigates fails with an [AssertionError]. A navigation asked for
  /// while widgets build is held before it comes here.
  TransactionOutcome navigate(
    TypedRouterState candidate, {
    List<NavigationStep> steps = const [],
    NavigationKind kind = NavigationKind.go,
  }) => switch (planned(candidate, steps: steps, kind: kind)) {
    TransactionPlanned(:final state) => _commit(state, kind),
    final outcome => outcome,
  };

  /// Runs [candidate] through [steps] without committing: the state they
  /// settle on, or [TransactionFailed]. Checks as [navigate] does.
  TransactionOutcome planned(
    TypedRouterState candidate, {
    List<NavigationStep> steps = const [],
    NavigationKind kind = NavigationKind.go,
  }) {
    _checkUsable();
    return _steps.planned(_state, candidate, steps, kind);
  }

  /// Commits [next], which [planned] settled on and whose leaving pages
  /// agreed to go.
  TransactionOutcome commit(
    TypedRouterState next, {
    NavigationKind kind = NavigationKind.go,
  }) {
    _checkUsable();
    return _commit(next, kind);
  }

  /// Commits [next] as it is, without steps: a change the router did not
  /// start, such as a page popped by the platform.
  TransactionOutcome applyExternalChange(TypedRouterState next) {
    _checkUsable();
    return _commit(next, _externalKind ?? NavigationKind.back);
  }

  /// Runs [change], whose changes made outside the router (a navigator
  /// popping a page) are of [kind] rather than [NavigationKind.back]: the
  /// router's own pop through the navigator.
  void labelled(NavigationKind kind, void Function() change) {
    _externalKind = kind;
    try {
      change();
    } finally {
      _externalKind = null;
    }
  }

  /// Whether [changeWhileBuilding] runs its changes now.
  bool get isChangingWhileBuilding => _announcement.isWhileBuilding;

  /// Runs [changes], which navigate while widgets build: the router checking
  /// its stack as it is shown. Listeners (the `Router` above among them, which
  /// cannot be marked dirty now) hear once, after the frame; whoever builds
  /// below reads [state] in this frame.
  void changeWhileBuilding(void Function() changes) =>
      _announcement.whileBuilding(changes);

  /// Adds [listener]; throws [StateError] after [dispose].
  @override
  void addListener(VoidCallback listener) {
    _checkUsable();
    super.addListener(listener);
  }

  /// Reports every entry as left (on screen and in branches not on
  /// screen), then releases the listeners. Any later navigation, added
  /// listener or second dispose throws [StateError]; removing one is fine.
  @override
  void dispose() {
    _checkUsable();
    _isDisposed = true;
    _entryLifecycle.stackDisposed(_state.allEntries);
    super.dispose();
  }

  TransactionOutcome _commit(TypedRouterState next, NavigationKind kind) {
    if (next == _state) return const TransactionUnchanged();
    final change = NavigationChange(previous: _state, next: next, kind: kind);
    final entriesThatLeft = _leftEntries.between(_state, next);
    _state = next;
    if (entriesThatLeft.isNotEmpty) {
      _entryLifecycle.entriesLeft(entriesThatLeft, next);
    }
    _announcement.tell(change, () => _isDisposed);
    return TransactionCommitted(next);
  }

  void _checkUsable() {
    if (_isDisposed) {
      throw StateError('The navigation controller was used after dispose.');
    }
  }
}
