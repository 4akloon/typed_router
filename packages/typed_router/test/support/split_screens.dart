// Screens of the split view tests: each counts its initState and dispose,
// so a test sees whether a change of width recreated it.

import 'package:material_ui/material_ui.dart';
import 'package:typed_router/typed_router.dart';

import 'tree_fixtures.dart';

/// How many times each screen was created and disposed, by label.
class ScreenLog {
  final Map<String, int> created = {};
  final Map<String, int> disposed = {};

  void _count(Map<String, int> counts, String label) =>
      counts.update(label, (count) => count + 1, ifAbsent: () => 1);
}

/// A screen with an app bar, a text field and, for the list, a long list.
class LoggedScreen extends StatefulWidget {
  const LoggedScreen({
    required this.label,
    required this.log,
    this.hasList = false,
    this.canPop = true,
    super.key,
  });

  final String label;
  final ScreenLog log;
  final bool hasList;
  final bool canPop;

  @override
  State<LoggedScreen> createState() => _LoggedScreenState();
}

class _LoggedScreenState extends State<LoggedScreen> {
  final TextEditingController _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.log._count(widget.log.created, widget.label);
  }

  @override
  void dispose() {
    widget.log._count(widget.log.disposed, widget.label);
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: widget.canPop,
    child: Scaffold(
      appBar: AppBar(title: Text(widget.label)),
      body: Column(
        children: [
          Text('${widget.label} body'),
          TextField(key: ValueKey('${widget.label} field'), controller: _text),
          if (widget.hasList)
            Expanded(
              child: ListView.builder(
                key: ValueKey('${widget.label} list'),
                itemCount: 60,
                itemBuilder: (context, index) =>
                    SizedBox(height: 48, child: Text('item $index')),
              ),
            ),
        ],
      ),
    ),
  );
}

/// The users list; shows the user open beside it, read through
/// [TypedRouterState.of].
class UsersScreen extends StatelessWidget {
  const UsersScreen({required this.log, this.canPop = true, super.key});

  final ScreenLog log;
  final bool canPop;

  @override
  Widget build(BuildContext context) {
    final selected = TypedRouterState.of(
      context,
    ).routeAfter(const UsersRoute());
    return Column(
      children: [
        Text('Open: ${selected ?? 'none'}'),
        Expanded(
          child: LoggedScreen(
            label: 'Users',
            log: log,
            hasList: true,
            canPop: canPop,
          ),
        ),
      ],
    );
  }
}
