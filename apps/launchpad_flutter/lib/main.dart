import 'dart:async';

import 'package:design_tokens/tokens/default.tokens.g.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';
import 'package:mfe_core/mfe_core.dart';

import 'app.host.g.dart';

void main() => runApp(const LaunchpadApp());

/// Only test harnesses should prewarm the library outside fake async.
Future<void> warmUpLaunchpad() => warmUpFederatedLibraries();

/// One bus, root scope, registry and state projection per app session.
final class LaunchpadSession {
  LaunchpadSession() {
    rootScope = DefaultMicroScope(bus: bus);
    final subscription = bus.on<TaskAdded>().listen(
      (event) => taskCount.value = event.tasks.length,
    );
    rootScope.onDispose(subscription.cancel);
    app = $LaunchpadHostMicroApp(
      bus: bus,
      homeBuilder: (context, params) => _Home(taskCount: taskCount),
      providedContracts: {'launchpad_tasks': launchpadTasksContractVersion},
      rootScope: rootScope,
    ).app;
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
              Text(
                'Your workspace',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              SizedBox(height: spacing),
              ValueListenableBuilder<int>(
                valueListenable: taskCount,
                builder: (context, count, _) => Text('Tasks added: $count'),
              ),
              SizedBox(height: spacing),
              FilledButton(
                onPressed: () => MicroNavigation.of(
                  context,
                ).push<Object?>(LaunchpadRoutes.tasks).ignore(),
                child: const Text('Open tasks'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
