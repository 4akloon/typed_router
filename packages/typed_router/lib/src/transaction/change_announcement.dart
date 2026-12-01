import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:typed_router/src/observer/field_equality_check.dart';
import 'package:typed_router/src/observer/navigation_change.dart';
import 'package:typed_router/src/observer/router_observers.dart';
import 'package:typed_router/src/transaction/frame_phase.dart';

/// Tells about a committed change: the router's observers first, then its
/// listeners, one change after another in the order they were made, even
/// when one is made while another is told (an observer that navigates). A
/// change made while widgets build is told after the frame, when the
/// `Router` above can rebuild; the listeners hear once for all of them.
class ChangeAnnouncement {
  /// Creates the announcement to [_observers], then [_notifyListeners];
  /// [_framePhase] tells when the frame ends.
  ChangeAnnouncement(this._framePhase, this._observers, this._notifyListeners)
    : _fieldCheck = FieldEqualityCheck(_observers);

  final FramePhase _framePhase;
  final RouterObservers _observers;
  final VoidCallback _notifyListeners;
  final FieldEqualityCheck _fieldCheck;
  final Queue<NavigationChange> _waiting = Queue();
  final List<NavigationChange> _afterFrame = [];
  bool _isTelling = false;
  bool _isWhileBuilding = false;

  /// Whether [whileBuilding] runs its changes now.
  bool get isWhileBuilding => _isWhileBuilding;

  /// Runs [changes], made while widgets build: what they commit is told
  /// after the frame.
  void whileBuilding(void Function() changes) {
    _isWhileBuilding = true;
    try {
      changes();
    } finally {
      _isWhileBuilding = false;
    }
  }

  /// Tells about [change]: now, or after the frame when it was made while
  /// widgets build, unless [isDisposed] by then.
  void tell(NavigationChange change, bool Function() isDisposed) {
    if (_isWhileBuilding) return _tellAfterFrame(change, isDisposed);
    _waiting.add(change);
    _tellWaiting();
  }

  void _tellAfterFrame(NavigationChange change, bool Function() isDisposed) {
    _afterFrame.add(change);
    if (_afterFrame.length > 1) return;
    _framePhase.afterFrame(() {
      final changes = [..._afterFrame];
      _afterFrame.clear();
      if (isDisposed()) return;
      _isTelling = true;
      try {
        changes.forEach(_told);
        _notifyListeners();
      } finally {
        _isTelling = false;
      }
      _tellWaiting();
    });
  }

  // The outermost call tells; a change made meanwhile waits its turn.
  void _tellWaiting() {
    if (_isTelling) return;
    _isTelling = true;
    try {
      while (_waiting.isNotEmpty) {
        _told(_waiting.removeFirst());
        _notifyListeners();
      }
    } finally {
      _isTelling = false;
    }
  }

  void _told(NavigationChange change) {
    assert(
      _fieldCheck.check([
        for (final entry in [
          ...change.previous.allEntries,
          ...change.next.allEntries,
        ])
          entry.route,
      ]),
      'Only warns.',
    );
    _observers.didNavigate(change);
  }
}
