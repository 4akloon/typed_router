import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';
import 'package:typed_router_example/catalogue/scenario.dart';
import 'package:typed_router_example/catalogue/scenario_frame.dart';
import 'package:typed_router_example/support/demo_button.dart';
import 'package:typed_router_example/support/material_page_factory.dart';
import 'package:typed_router_example/support/router_demo.dart';

const observersScenario = Scenario(
  title: 'Observers and names',
  summary: 'NavigatorObserver on the router; RouteNode.name on the pages.',
  instructions: [
    'The log shows what a NavigatorObserver passed to TypedRouter hears '
        '(Sentry and analytics take one): the pages carry their node\'s '
        'name.',
    'Open the rooms shell and a room: the root observers hear the shell\'s '
        'navigator too, as go_router\'s do.',
    'The "router" lines come from a TypedRouterObserver: the kind of each '
        'change (go, push, pop, back for the back button or a gesture) and '
        'the screen it shows, named with router.nameOf.',
  ],
  build: _build,
);

Widget _build(ScenarioFrame frame) {
  final log = ValueNotifier<List<String>>(const []);
  // Observers hear a navigator while it builds: show it after the frame.
  void add(String line) => WidgetsBinding.instance.addPostFrameCallback(
    (timeStamp) => log.value = [...log.value, line],
  );
  return RouterDemo(
    frame: frame,
    createRouter: () {
      late final TypedRouter router;
      router = TypedRouter(
        routes: _routes(log),
        initialRoute: const HomeRoute(),
        pageFactory: const MaterialPageFactory(),
        observers: [_LogObserver(add)],
        routerObservers: [_RouterLog(add, () => router)],
      );
      return router;
    },
  );
}

List<TreeNode<NoParentRoute>> _routes(ValueNotifier<List<String>> log) => [
  RouteNode<HomeRoute>(
    name: 'home',
    build: (context, home) => _LogPage('Home', log, next: const RoomsRoute()),
  ),
  ShellNode<NoParentRoute>(
    builder: (context, state, navigator) => navigator,
    children: [
      RouteNode<RoomsRoute>(
        name: 'rooms',
        build: (context, rooms) =>
            _LogPage('Rooms', log, next: const RoomRoute()),
        children: [
          RouteNode<RoomRoute>(
            name: 'room',
            build: (context, room) => _LogPage('Room', log),
          ).withParent((room) => const RoomsRoute()),
        ],
      ),
    ],
  ),
];

/// Writes every change of the router's state to the log: its kind and the
/// name of the screen on top.
class _RouterLog extends TypedRouterObserver {
  _RouterLog(this._add, this._router);

  final void Function(String line) _add;

  // The router is made with this observer, so it comes later.
  final TypedRouter Function() _router;

  @override
  void didNavigate(NavigationChange change) => _add(
    'router: ${change.kind.name} ${_router().nameOf(change.next.top)}',
  );
}

/// Writes what it hears to the log.
class _LogObserver extends NavigatorObserver {
  _LogObserver(this._add);

  final void Function(String line) _add;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _add('observer: push ${route.settings.name}');

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _add('observer: pop ${route.settings.name}');
}

class _LogPage extends StatelessWidget {
  const _LogPage(this.title, this.log, {this.next});

  final String title;
  final ValueNotifier<List<String>> log;
  final TypedRoute<Object?>? next;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Column(
      children: [
        if (next case final next?)
          DemoButton(
            'push $next',
            onPressed: () => TypedRouter.of(context).push(next),
          ),
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: log,
            builder: (context, lines, child) => ListView(
              children: [for (final line in lines.reversed) Text(line)],
            ),
          ),
        ),
      ],
    ),
  );
}

class HomeRoute extends TypedRoute<void> {
  const HomeRoute();

  @override
  List<Object?> get fields => const [];
}

class RoomsRoute extends TypedRoute<void> {
  const RoomsRoute();

  @override
  List<Object?> get fields => const [];
}

class RoomRoute extends TypedRoute<void> {
  const RoomRoute();

  @override
  List<Object?> get fields => const [];
}
