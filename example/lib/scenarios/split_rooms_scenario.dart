import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';
import 'package:typed_router_example/catalogue/scenario.dart';
import 'package:typed_router_example/catalogue/scenario_frame.dart';
import 'package:typed_router_example/support/demo_button.dart';
import 'package:typed_router_example/support/demo_page.dart';
import 'package:typed_router_example/support/material_page_factory.dart';
import 'package:typed_router_example/support/router_demo.dart';

const splitRoomsScenario = Scenario(
  title: 'Rooms | room',
  summary:
      'SplitShellNode: Miller columns on a wide window, a stack on a '
      'narrow one; the same state either way.',
  instructions: [
    'Wide: rooms on the left, "Pick a room" on the right. Tap a room: it '
        'opens beside the list, which highlights it. Tap another: it '
        'replaces the first (go), and back returns to the placeholder.',
    'Open "members" in a room: the columns shift, the room moves left and '
        'the members open beside it. The room column is a page of its own: '
        'its back button closes it and the members; back closes the members.',
    'Resize the window (or rotate): the same rooms and room stay, with '
        'their text and scroll; narrow, back reveals the real list.',
  ],
  build: _build,
);

Widget _build(ScenarioFrame frame) => RouterDemo(
  frame: frame,
  createRouter: () => TypedRouter(
    routes: _routes,
    initialRoute: const SplitRoomsRoute(),
    pageFactory: const MaterialPageFactory(),
  ),
);

final List<TreeNode<NoParentRoute>> _routes = [
  SplitShellNode<NoParentRoute>(
    maximumColumns: (size) => size.width >= 600 ? 2 : 1,
    children: [
      RouteNode<SplitRoomsRoute>(
        build: (context, rooms) => const _RoomsList(),
        placeholder: (context, rooms) =>
            const Center(child: Text('Pick a room')),
        children: [
          RouteNode<SplitRoomRoute>(
            build: (context, room) => DemoPage(
              title: 'Room ${room.number}',
              text: 'Type a message, then resize the window.',
              actions: [
                const TextField(
                  decoration: InputDecoration(labelText: 'Message'),
                ),
                DemoButton(
                  'members',
                  onPressed: () => TypedRouter.of(
                    context,
                  ).push(SplitMembersRoute(room.number)),
                ),
              ],
            ),
            children: [
              RouteNode<SplitMembersRoute>(
                build: (context, members) => DemoPage(
                  title: 'Members of room ${members.number}',
                  actions: const [],
                ),
              ).withParent((members) => SplitRoomRoute(members.number)),
            ],
          ).withParent((room) => const SplitRoomsRoute()),
        ],
      ),
    ],
  ),
];

class SplitRoomsRoute extends TypedRoute<void> {
  const SplitRoomsRoute();

  @override
  List<Object?> get fields => const [];
}

class SplitRoomRoute extends TypedRoute<void> {
  const SplitRoomRoute(this.number);

  final int number;

  @override
  List<Object?> get fields => [number];
}

class SplitMembersRoute extends TypedRoute<void> {
  const SplitMembersRoute(this.number);

  final int number;

  @override
  List<Object?> get fields => [number];
}

/// The rooms; highlights the room open beside it.
class _RoomsList extends StatelessWidget {
  const _RoomsList();

  @override
  Widget build(BuildContext context) {
    final open = TypedRouterState.of(
      context,
    ).routeAfter(const SplitRoomsRoute());
    return Scaffold(
      appBar: AppBar(title: const Text('Rooms')),
      body: ListView(
        children: [
          for (var number = 1; number <= 20; number++)
            ListTile(
              title: Text('Room $number'),
              selected: open == SplitRoomRoute(number),
              onTap: () => TypedRouter.of(context).go(SplitRoomRoute(number)),
            ),
        ],
      ),
    );
  }
}
