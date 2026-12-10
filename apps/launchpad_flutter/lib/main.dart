import 'dart:async';

import 'package:design_tokens_flutter/tokens/default.tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';
import 'package:launchpad_tasks_feature/launchpad_tasks_feature.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:mfe_ui_flutter/mfe_ui_flutter.dart';

import 'app.host.g.dart';

void main() => runApp(const LaunchpadApp());

/// Only test harnesses should prewarm the library outside fake async.
Future<void> warmUpLaunchpad() => warmUpFederatedLibraries();

/// One bus, root scope, registry and state projection per app session.
final class LaunchpadSession {
  LaunchpadSession() {
    rootScope = DefaultMicroScope(bus: bus);
    _counter = LaunchpadTaskCounter.attachToScope(rootScope);
    _counter.addListener(_syncTaskCount);
    rootScope.onDispose(() => _counter.removeListener(_syncTaskCount));
    _hostMicroApp = $LaunchpadHostMicroApp(
      bus: bus,
      rootScope: rootScope,
      homeBuilder: (context, params) => MfeFlutterViewHost<int>(
        params: params,
        controllerFactory: LaunchpadHomeController.new,
      ),
      providedContracts: <String, String>{
        'launchpad_tasks': launchpadTasksContractVersion,
      },
    );
  }

  void _syncTaskCount() {
    taskCount.value = _counter.value;
  }

  final bus = MicroContractBus();
  final taskCount = ValueNotifier<int>(0);
  late final MicroScope rootScope;
  late final LaunchpadTaskCounter _counter;
  late final $LaunchpadHostMicroApp _hostMicroApp;

  MicroApp get app => _hostMicroApp.app;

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
