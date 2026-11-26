import 'dart:async';

import 'package:design_tokens/tokens/default.tokens.g.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';
import 'package:launchpad_tasks_contract/tasks_graph.dart';
import 'package:launchpad_tasks_flutter_mfe/tasks_module.dart' deferred as tasks;
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_core/mfe_core.dart';

void main() => runApp(const LaunchpadApp());

/// Only test harnesses should prewarm the library outside fake async.
Future<void> warmUpLaunchpad() => tasks.loadLibrary();

const _host = MfeGraphDescriptor(
  mfeId: 'launchpad_host',
  moduleUri: 'package:launchpad_flutter/main.dart',
  nodes: [
    PageNodeSpec(id: 'launchpad.home', segments: []),
    MountNodeSpec(
      id: 'launchpad.tasks.mount',
      parent: 'launchpad.home',
      addressId: LaunchpadTasksAddress.nodeId,
    ),
  ],
);

/// One bus, root scope, registry and state projection per app session.
final class LaunchpadSession {
  LaunchpadSession() {
    rootScope = DefaultMicroScope(bus: bus);
    final subscription = bus.on<TaskAdded>().listen(
      (event) => taskCount.value = event.tasks.length,
    );
    rootScope.onDispose(subscription.cancel);
    app = MicroApp(
      bus: bus,
      host: _host,
      modules: [launchpadTasksGraph],
      addressBindings: const {
        LaunchpadTasksAddress.nodeId: 'launchpad_tasks',
      },
      hostBuilders: {
        'launchpad.home': (context, params) => _Home(taskCount: taskCount),
      },
      loaders: {'launchpad_tasks': tasks.loadLibrary},
      moduleBuilders: {
        'launchpad_tasks': (scope) => tasks.LaunchpadTasksModule(scope),
      },
      providedContracts: {
        'launchpad_tasks': launchpadTasksContractVersion,
      },
      rootScope: rootScope,
    );
  }

  final bus = MicroContractBus();
  final taskCount = ValueNotifier<int>(0);
  late final MicroScope rootScope;
  late final MicroApp app;

  Future<void> dispose() async {
    await app.registry.dispose();
    taskCount.dispose();
    bus.dispose();
  }
}

class LaunchpadApp extends StatefulWidget {
  const LaunchpadApp({super.key, this.session, this.initialRoute});
  final LaunchpadSession? session;
  final String? initialRoute;

  @override
  State<LaunchpadApp> createState() => _LaunchpadAppState();
}

class _LaunchpadAppState extends State<LaunchpadApp> {
  late final _session = widget.session ?? LaunchpadSession();
  late final _router = MicroRouterConfig(
    registry: _session.app.registry,
    initialRoute: widget.initialRoute,
  );

  @override
  void dispose() {
    _router.dispose();
    if (widget.session == null) unawaited(_session.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Launchpad',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      extensions: [MfeDesignTokens.baseline()],
    ),
    darkTheme: ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      extensions: [MfeDesignTokens.dark()],
    ),
    routerConfig: _router,
  );
}

class _Home extends StatelessWidget {
  const _Home({required this.taskCount});
  final ValueListenable<int> taskCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final spacing = tokens.resolveSpacing(tokens.spacingLg);
    return Scaffold(
      appBar: AppBar(title: const Text('Launchpad')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: EdgeInsets.all(spacing),
            shrinkWrap: true,
            children: [
              Text('Your workspace', style: Theme.of(context).textTheme.headlineSmall),
              SizedBox(height: spacing),
              ValueListenableBuilder<int>(
                valueListenable: taskCount,
                builder: (context, count, _) => Text('Tasks added: $count'),
              ),
              SizedBox(height: spacing),
              FilledButton(
                onPressed: () => MicroNavigation.of(context)
                    .push<Object?>(LaunchpadRoutes.tasks).ignore(),
                child: const Text('Open tasks'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
