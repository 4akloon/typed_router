import 'package:flutter/widgets.dart';
import 'package:typed_router/src/page/page_request.dart';

/// Turns a built screen into a [Page] for the navigator.
///
/// The router has one factory for every route, and a `RouteNode` may have
/// its own (a sheet, a dialog). The library ships no factory, so it imports
/// no design system: implement one for yours in a few lines. The README has
/// the recipes for `MaterialPage` (`package:material_ui`) and
/// `CupertinoPage` (`package:cupertino_ui`).
///
/// The page must use [PageRequest.key] (the router throws [StateError]
/// otherwise) and [PageRequest.name] (in debug, an assertion fails
/// otherwise; a release build works without it). Its route must show the
/// child of the page it currently holds, as `MaterialPage` and
/// `CupertinoPage` do: the router
/// updates a page in place (a shell's page gets a new navigator on every
/// navigation), and a route that keeps the first child shows a stale
/// screen. A factory does
/// not decide whether a page takes back gestures: the router does.
///
/// ```dart
/// class FadePageFactory implements PageFactory {
///   const FadePageFactory();
///
///   @override
///   Page<T> createPage<T>(PageRequest request) => FadePage<T>(
///     key: request.key,
///     name: request.name,
///     child: request.child,
///   );
/// }
/// ```
///
/// {@category page-factories}
abstract interface class PageFactory {
  /// Creates the page that shows [request]'s screen, typed with the
  /// result [T] of its route.
  ///
  /// [T] is the result type of a route opened by `push<T>` (and `replace`,
  /// `pushReplacement`, `pushAndRemoveUntil`), as with `Navigator.push<T>`:
  /// the page's route then rejects a popped result of another type before
  /// it closes, on `Navigator.pop` and on the router's `pop` alike. A route
  /// opened by `go` or a redirect, and a shell's or tabs' page, get
  /// `Object?` and take any result, as in go_router. A page that `replace`
  /// updates in place keeps the type it was created with: a page of
  /// `Object?` stays one (the router's `pop` still checks the type).
  Page<T> createPage<T>(PageRequest request);
}
