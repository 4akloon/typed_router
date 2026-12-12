/// How the router's state changed: which operation, or what outside the
/// router, made a [NavigationChange].
///
/// A redirect is not a kind of its own: the change has the kind of the
/// operation it redirected.
///
/// {@category observers}
enum NavigationKind {
  /// `TypedRouter.go`.
  go,

  /// `TypedRouter.push`.
  push,

  /// `TypedRouter.pop` of a page.
  pop,

  /// `TypedRouter.popUntil`.
  popUntil,

  /// `TypedRouter.replace`.
  replace,

  /// `TypedRouter.pushReplacement`.
  pushReplacement,

  /// `TypedRouter.pushAndRemoveUntil`.
  pushAndRemoveUntil,

  /// A page closed past the router: the system back button, the predictive
  /// back gesture, the iOS swipe, `Navigator.pop`, `Navigator.maybePop` (a
  /// `BackButton`), and back on a page with `onExit`. `Navigator.pop` of the
  /// only page is one too: debug reports it, and the router shows that page
  /// again, made anew.
  back,

  /// `StatefulShell.goBranch` or `goBranchAt`.
  branchSwitch,

  /// `StatefulShell.resetBranch` or `resetBranchAt`.
  branchReset,

  /// The router checked its stack again: when it is shown, on
  /// `refreshListenable`, on `TypedRouter.refresh`, when an inherited widget
  /// a redirect reads changes, and after a navigation that waited for
  /// `onExit`.
  recheck;

  /// Whether the change returns to a page below: [pop], [popUntil] and
  /// [back].
  bool get isReturn => this == pop || this == popUntil || this == back;
}
