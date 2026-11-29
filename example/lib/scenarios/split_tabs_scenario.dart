import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';
import 'package:typed_router_example/catalogue/scenario.dart';
import 'package:typed_router_example/catalogue/scenario_frame.dart';
import 'package:typed_router_example/scenarios/split_tabs_routes.dart';
import 'package:typed_router_example/support/demo_button.dart';
import 'package:typed_router_example/support/demo_page.dart';
import 'package:typed_router_example/support/material_page_factory.dart';
import 'package:typed_router_example/support/router_demo.dart';

const splitTabsScenario = Scenario(
  title: 'Users | user in a tab',
  summary:
      'A split inside a tab with a builder of its own: column widths from '
      'a marker interface on the routes, a divider, Esc.',
  instructions: [
    'Tap a user, then "games": the columns shift to user | games; the '
        'user and the games are wide columns (WideColumn on their routes). '
        'Back shifts them back.',
    'Switch to Settings and back: the users tab keeps its list and detail.',
    'Esc closes the top detail: the split\'s builder binds it '
        '(Navigator.maybePop from the frame).',
  ],
  build: _build,
);

Widget _build(ScenarioFrame frame) => RouterDemo(
  frame: frame,
  createRouter: () => TypedRouter(
    routes: _routes,
    initialRoute: const SplitUsersRoute(),
    pageFactory: const MaterialPageFactory(),
  ),
);

class _UsersBranch {}

class _SettingsBranch {}

final List<TreeNode<NoParentRoute>> _routes = [
  StatefulShellNode(
    builder: (context, state, shell) => Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: shell.goBranchAt,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.people), label: 'Users'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    ),
    branches: [
      BranchNode<_UsersBranch>(
        initial: const SplitUsersRoute(),
        children: [_usersSplit],
      ),
      BranchNode<_SettingsBranch>(
        initial: const SplitSettingsRoute(),
        children: [
          RouteNode<SplitSettingsRoute>(
            build: (context, route) =>
                const DemoPage(title: 'Settings', actions: []),
          ),
        ],
      ),
    ],
  ),
];

final _usersSplit = SplitShellNode<NoParentRoute>(
  maximumColumns: (size) => size.width >= 600 ? 2 : 1,
  builder: (context, state, columns) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          Navigator.maybePop(context),
    },
    child: Row(
      children: [
        for (final (index, column) in columns.indexed) ...[
          if (index > 0) const VerticalDivider(width: 1),
          Expanded(
            flex: column.route is WideColumn ? 2 : 1,
            child: column.child,
          ),
        ],
      ],
    ),
  ),
  children: [
    RouteNode<SplitUsersRoute>(
      build: (context, route) => const SplitUsersList(),
      placeholder: (context, route) => const Center(child: Text('Pick a user')),
      children: [
        RouteNode<SplitUserRoute>(
          build: (context, user) => DemoPage(
            title: 'User ${user.number}',
            actions: [
              DemoButton(
                'games',
                onPressed: () => TypedRouter.of(
                  context,
                ).push(SplitGamesRoute(user.number)),
              ),
            ],
          ),
          children: [
            RouteNode<SplitGamesRoute>(
              build: (context, games) => DemoPage(
                title: 'Games of user ${games.number}',
                actions: const [],
              ),
            ).withParent((games) => SplitUserRoute(games.number)),
          ],
        ).withParent((user) => const SplitUsersRoute()),
      ],
    ),
  ],
);
