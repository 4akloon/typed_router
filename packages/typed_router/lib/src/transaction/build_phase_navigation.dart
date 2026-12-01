import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/observer/router_observers.dart';
import 'package:typed_router/src/observer/router_warning.dart';
import 'package:typed_router/src/transaction/frame_phase.dart';
import 'package:typed_router/src/transaction/navigation_controller.dart';

/// Holds a navigation the app asks for while widgets build (from `initState`,
/// a `LayoutBuilder`, an observer's callback) until the frame is done, then
/// runs it, from the state as it is then: the same in debug and release.
///
/// `Navigator` and go_router assert here in debug, losing the navigation,
/// and apply it in release. Debug reports it, so the code gets fixed; the
/// navigation applies anyway. The router's own changes while it builds
/// (checking its stack) and a redirect that navigates are not held: the
/// controller takes the first and fails the second.
class BuildPhaseNavigation {
  /// Creates the hold over [_framePhase], which knows whether widgets
  /// build, for navigations of [_controller]; [_observers] hear the warning.
  BuildPhaseNavigation(this._framePhase, this._controller, this._observers);

  final FramePhase _framePhase;
  final NavigationController _controller;
  final RouterObservers _observers;

  /// Runs [navigation] now, or after the frame while widgets build; a
  /// router disposed meanwhile drops it.
  void run(NavigationKind kind, void Function() navigation) {
    if (!_isHeld) return navigation();
    _report(kind);
    _framePhase.afterFrame(() {
      if (!_controller.isDisposed) navigation();
    });
  }

  /// Runs [navigation], which completes with a page's result, now or after
  /// the frame; the future completes with that result, or the error the
  /// navigation throws, either way. A router disposed meanwhile completes it
  /// with `null`, as it completes every push.
  Future<T?> runAwaited<T>(
    NavigationKind kind,
    Future<T?> Function() navigation,
  ) {
    if (!_isHeld) return navigation();
    _report(kind);
    final result = Completer<T?>();
    _framePhase.afterFrame(
      () => result.complete(
        _controller.isDisposed ? null : Future.sync(navigation),
      ),
    );
    return result.future;
  }

  bool get _isHeld =>
      _framePhase.isBuilding && !_controller.isChangingWhileBuilding;

  void _report(NavigationKind kind) {
    assert(() {
      _observers.didWarn(NavigationDuringBuildWarning(kind));
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: FlutterError(
            'Navigation was requested while widgets build.\n'
            'The router applies it after the frame. Navigate from a callback, '
            'or schedule it with addPostFrameCallback.',
          ),
          library: 'typed_router',
          context: ErrorDescription('while widgets build'),
        ),
      );
      return true;
    }(), 'Only reported in debug; the navigation is held either way.');
  }
}
