import 'package:design_tokens/tokens/default.tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_core/mfe_core.dart';

part 'tasks_module.mfe.g.dart';

/// Owns demo data for this session, not for the process or a route widget.
final class _TaskStore {
  final _tasks = <String>[];
  List<String> get snapshot => List<String>.unmodifiable(_tasks);

  Future<MicroResolution<TaskResult>> add(
    AddTaskIntent intent,
    MicroContractBus bus,
  ) async {
    final title = intent.title.trim();
    if (title.isEmpty) {
      return const MicroCancelled<TaskResult>('Enter a task title.');
    }
    _tasks.add(title);
    bus.fireEvent(TaskAdded(snapshot));
    return MicroCompleted<TaskResult>(TaskAddedResult(_tasks.length));
  }
}

/// The source declaration for generated module, descriptor and sandbox.
@MicroFrontend('launchpad_tasks', requires: {'launchpad_tasks': '^0.1.0'})
final class LaunchpadTasksModule {
  static void onRegister(MicroContractBus bus, MicroScope scope) {
    final store = _TaskStore();
    scope.registerSingleton<_TaskStore>(store);
    final subscription = bus.registerIntentHandler<AddTaskIntent, TaskResult>(
      (intent) => store.add(intent, bus),
    );
    scope.onDispose(subscription.cancel);
  }

  @MicroRoute(LaunchpadRoutes.tasks, id: LaunchpadTasksAddress.nodeId)
  static Widget tasksPage(BuildContext context) => const _TaskPage();
}

class _TaskPage extends StatefulWidget {
  const _TaskPage();

  @override
  State<_TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends State<_TaskPage> {
  final _input = TextEditingController();
  String? _error;
  bool _pending = false;
  MicroScope? _scope;
  late Stream<TaskAdded> _events;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = MicroScopeProvider.of(context);
    if (!identical(_scope, scope)) {
      _scope = scope;
      _events = scope.bus.on<TaskAdded>();
    }
  }

  Future<void> _add() async {
    if (_pending) return;
    final bus = MicroScopeProvider.of(context).bus;
    setState(() {
      _pending = true;
      _error = null;
    });
    try {
      final result = await bus.dispatch<AddTaskIntent, TaskResult>(
        AddTaskIntent(_input.text),
      );
      if (!mounted) return;
      switch (result) {
        case MicroCompleted<TaskResult>():
          _input.clear();
        case MicroCancelled<TaskResult>(:final reason):
          _error = reason ?? 'Cancelled.';
        case MicroFaulted<TaskResult>():
          _error = 'Task could not be added. Try again.';
      }
    } catch (_) {
      if (mounted) _error = 'Task could not be added. Try again.';
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = MicroScopeProvider.of(context);
    final tokens = context.tokens;
    final spacing = tokens.resolveSpacing(tokens.spacingLg);
    return Scaffold(
      appBar: AppBar(title: const Text('Tasks')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: StreamBuilder<TaskAdded>(
            stream: _events,
            initialData: TaskAdded(scope.get<_TaskStore>().snapshot),
            builder: (context, snapshot) {
              final tasks = snapshot.data?.tasks ?? const <String>[];
              return ListView(
                padding: EdgeInsets.all(spacing),
                children: [
                  TextField(
                    key: const Key('task-title'),
                    controller: _input,
                    decoration: InputDecoration(
                      labelText: 'Task title',
                      errorText: _error,
                    ),
                    onSubmitted: (_) => _add(),
                  ),
                  SizedBox(height: spacing),
                  FilledButton(
                    onPressed: _pending ? null : _add,
                    child: const Text('Add task'),
                  ),
                  SizedBox(height: spacing),
                  if (tasks.isEmpty) const Text('No tasks yet.'),
                  for (final task in tasks)
                    ListTile(
                      leading: const Icon(Icons.check_circle_outline),
                      title: Text(task),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
