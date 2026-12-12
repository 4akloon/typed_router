import 'package:flutter/widgets.dart';
import 'package:typed_router/src/anchor/anchored_navigation.dart';
import 'package:typed_router/src/anchor/captured_anchors.dart';
import 'package:typed_router/src/anchor/route_anchor.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/router/typed_router.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/tree/navigator_slot.dart';

/// A view of a router bound to a context, or to values given without one:
/// its navigations that open a page take the [RouteAnchor]s above the
/// context, captured at the call, and the given values over those of their
/// types. Everything else is the router's.
///
/// What `TypedRouter.of` and `TypedRouter.anchoredAt` return; equal to the
/// router, not identical. Internal: not exported.
class AnchoredRouter implements TypedRouter {
  /// A view of [_router] navigating through [_navigation] with the anchors
  /// of [_context] (none when `null` or collected), overridden by [_given].
  /// The context is held weakly: a view kept longer than its screen does
  /// not keep the screen's widgets alive.
  AnchoredRouter(
    this._router,
    this._navigation, [
    this._context,
    this._given = CapturedAnchors.none,
  ]);

  final TypedRouter _router;
  final AnchoredNavigation _navigation;
  final WeakReference<BuildContext>? _context;
  final CapturedAnchors _given;

  CapturedAnchors get _anchors =>
      _navigation.capturedAt(_context?.target).overriddenBy(_given);

  /// Whether this is a view of [router].
  bool isViewOf(TypedRouter router) => identical(_router, router);

  @override
  TypedRouter anchoredAt<T extends Object>(T value) => AnchoredRouter(
    _router,
    _navigation,
    _context,
    _given.overriddenBy(
      CapturedAnchors.only(
        RouteAnchor<T>(value: value, child: const SizedBox.shrink()),
      ),
    ),
  );

  @override
  void go(TypedRoute<Object?> route) => _navigation.go(route, _anchors);

  @override
  Future<T?> push<T>(TypedRoute<T> route) => _navigation.push(route, _anchors);

  @override
  Future<T?> replace<T>(TypedRoute<T> route) =>
      _navigation.replace(route, _anchors);

  @override
  Future<T?> pushReplacement<T>(TypedRoute<T> route) =>
      _navigation.pushReplacement(route, _anchors);

  @override
  Future<T?> pushAndRemoveUntil<T>(
    TypedRoute<T> route,
    bool Function(TypedRoute<Object?> route) predicate,
  ) => _navigation.pushAndRemoveUntil(route, predicate, _anchors);

  @override
  TypedRouterState get state => _router.state;

  @override
  void pop<T>([T? result]) => _router.pop(result);

  @override
  bool get canPop => _router.canPop;

  @override
  void popUntil(bool Function(TypedRoute<Object?> route) predicate) =>
      _router.popUntil(predicate);

  // The view only passes on what a test calls on it.
  @override
  TypedRouterState stateAfterGo(TypedRoute<Object?> route) =>
      // ignore: invalid_use_of_visible_for_testing_member
      _router.stateAfterGo(route);

  @override
  TypedRouterState stateAfterPush(TypedRoute<Object?> route) =>
      // ignore: invalid_use_of_visible_for_testing_member
      _router.stateAfterPush(route);

  @override
  void refresh() => _router.refresh();

  @override
  NavigatorState? get navigator => _router.navigator;

  @override
  String? nameOf(TypedRoute<Object?> route) => _router.nameOf(route);

  @override
  NavigatorState? navigatorOf(NavigatorSlot slot) => _router.navigatorOf(slot);

  @override
  RouterDelegate<Object> get routerDelegate => _router.routerDelegate;

  @override
  RouteInformationParser<Object>? get routeInformationParser =>
      _router.routeInformationParser;

  @override
  RouteInformationProvider? get routeInformationProvider =>
      _router.routeInformationProvider;

  @override
  BackButtonDispatcher get backButtonDispatcher => _router.backButtonDispatcher;

  @override
  void addListener(VoidCallback listener) => _router.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _router.removeListener(listener);

  @override
  void dispose() => _router.dispose();

  /// Equal to its router and to the router's other views.
  @override
  bool operator ==(Object other) => _router == other;

  @override
  int get hashCode => _router.hashCode;

  @override
  String toString() => _router.toString();
}
