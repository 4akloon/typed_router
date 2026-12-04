import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

// The routes and the list of the users | user scenario.

/// A marker of the scenario's own: a route whose column is twice as wide.
abstract interface class WideColumn {}

class SplitUsersRoute extends TypedRoute<void> {
  const SplitUsersRoute();

  @override
  List<Object?> get fields => const [];
}

class SplitUserRoute extends TypedRoute<void> implements WideColumn {
  const SplitUserRoute(this.number);

  final int number;

  @override
  List<Object?> get fields => [number];
}

class SplitGamesRoute extends TypedRoute<void> implements WideColumn {
  const SplitGamesRoute(this.number);

  final int number;

  @override
  List<Object?> get fields => [number];
}

class SplitSettingsRoute extends TypedRoute<void> {
  const SplitSettingsRoute();

  @override
  List<Object?> get fields => const [];
}

/// The users; highlights the user open beside it.
class SplitUsersList extends StatelessWidget {
  const SplitUsersList({super.key});

  @override
  Widget build(BuildContext context) {
    final open = TypedRouterState.of(
      context,
    ).routeAfter(const SplitUsersRoute());
    return Scaffold(
      appBar: AppBar(title: const Text('Users')),
      body: ListView(
        children: [
          for (var number = 1; number <= 5; number++)
            ListTile(
              title: Text('User $number'),
              selected: open == SplitUserRoute(number),
              onTap: () => TypedRouter.of(context).go(SplitUserRoute(number)),
            ),
        ],
      ),
    );
  }
}
