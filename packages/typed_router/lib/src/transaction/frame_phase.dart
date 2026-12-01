import 'package:flutter/scheduler.dart';

/// Tells whether the framework is building widgets right now.
///
/// A navigation the app asks for while widgets build waits for the end of
/// the frame (`BuildPhaseNavigation`). A router can exist and navigate
/// before the binding (in `main`, before `runApp`): nothing builds then.
abstract interface class FramePhase {
  /// The phase reported by [SchedulerBinding] once [hasBinding] says the
  /// binding exists (the router is shown); not building before. Answers in
  /// release builds too.
  factory FramePhase.scheduler({required bool Function() hasBinding}) =
      _SchedulerFramePhase;

  /// Whether the current frame is in its build phase.
  bool get isBuilding;

  /// Calls [callback] once the current frame is done.
  void afterFrame(VoidCallback callback);
}

class _SchedulerFramePhase implements FramePhase {
  _SchedulerFramePhase({required this._hasBinding});

  final bool Function() _hasBinding;

  // Asking SchedulerBinding.instance before the binding exists fails, and
  // nothing tells so in release but the router being shown.
  @override
  bool get isBuilding =>
      _hasBinding() &&
      SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks;

  @override
  void afterFrame(VoidCallback callback) =>
      SchedulerBinding.instance.addPostFrameCallback((_) => callback());
}
