# Page factories

A `PageFactory` turns a screen built by a node into a `Page` for the
navigator. The router has one factory for every route, and a `RouteNode`
(or a shell, or tabs) may have its own.

The library ships no factory, so the core imports no design system and
works the same with Material, Cupertino or your own. A factory is a few
lines: copy the recipe for your design system into the app.

`createPage<T>` gets the result type of the route: a route opened by
`push` gets its own, so the page's route refuses a popped result of
another type, as after `Navigator.push<T>`; a route opened by `go`, and a
shell's or tabs' page, get `Object?`. Pass `T` on to the page.

## Material

```dart
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

class MaterialPageFactory implements PageFactory {
  const MaterialPageFactory({this.fullscreenDialog = false});

  final bool fullscreenDialog;

  @override
  Page<T> createPage<T>(PageRequest request) => MaterialPage<T>(
    key: request.key,
    name: request.name,
    fullscreenDialog: fullscreenDialog,
    child: request.child,
  );
}
```

## Cupertino

```dart
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:typed_router/typed_router.dart';

class CupertinoPageFactory implements PageFactory {
  const CupertinoPageFactory({this.fullscreenDialog = false});

  final bool fullscreenDialog;

  @override
  Page<T> createPage<T>(PageRequest request) => CupertinoPage<T>(
    key: request.key,
    name: request.name,
    fullscreenDialog: fullscreenDialog,
    child: request.child,
  );
}
```

`package:flutter/material.dart` and `package:flutter/cupertino.dart` work
too; Flutter 3.50 deprecates them in favour of these packages.

## The rules of a factory

- **Pass `request.key` and `request.name` to the page.** The key ties the
  page to its stack entry; the name is the node's `name`, which observers
  see as `RouteSettings.name`. The router throws a `StateError` for a page
  without either.
- **The route shows the child of the page it holds now.** The router
  updates pages in place (`replace`, a shell's page gets a new navigator
  on every navigation). `MaterialPage` and `CupertinoPage` do this; a
  custom route must read its current page from `settings`, not keep the
  child it was created with.
- **Back gestures are the router's call.** A factory does not decide
  whether a page takes the back gesture.
- Give a factory `==` and `hashCode` if the app compares factories.

## A factory for one route

A node's `pageFactory` replaces the router's for that route: a full-screen
dialog, a custom transition.

```dart
RouteNode<FiltersRoute>(
  pageFactory: const MaterialPageFactory(fullscreenDialog: true),
  build: (context, filters) => const FiltersScreen(),
)
```

## A custom transition

A fade instead of the platform's slide. Note how the route reads its
current page from `settings`:

```dart
class FadePageFactory implements PageFactory {
  const FadePageFactory();

  @override
  Page<T> createPage<T>(PageRequest request) =>
      FadePage<T>(key: request.key, name: request.name, child: request.child);
}

class FadePage<T> extends Page<T> {
  const FadePage({required this.child, super.key, super.name});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => _FadeRoute<T>(this);
}

class _FadeRoute<T> extends PageRoute<T> {
  _FadeRoute(FadePage<T> page) : super(settings: page);

  // The page the navigator holds now: the router updates it in place.
  FadePage<T> get _page => settings as FadePage<T>;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 400);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _page.child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(opacity: animation, child: child);
}
```

## Testing a factory

`PageRequest` has a public constructor for the app's own factory tests:

```dart
final page = const FadePageFactory().createPage<Object?>(
  const PageRequest(key: ValueKey('rooms'), child: Text('Rooms')),
);
expect(page.key, const ValueKey('rooms'));
```
