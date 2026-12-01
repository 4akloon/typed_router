/// What stays the same while a stack entry stays on a stack: an entry that
/// only got its route anew holds the same one, so it did not leave (its push
/// waits on, its `onExit` is not asked). Compared by identity.
///
/// Internal: not exported.
class EntryContinuity {
  /// Creates the continuity of a new entry.
  EntryContinuity();

  @override
  String toString() => 'EntryContinuity(${identityHashCode(this)})';
}
