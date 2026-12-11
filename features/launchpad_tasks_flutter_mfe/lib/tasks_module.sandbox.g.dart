// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// MicroSandboxGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND

import 'package:flutter/material.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:design_tokens_flutter/tokens/default.tokens.g.dart';
import 'tasks_module.dart';

void main() {
  runApp(const _MicroSandboxApp());
}

class _MicroSandboxApp extends StatefulWidget {
  const _MicroSandboxApp();

  @override
  State<_MicroSandboxApp> createState() => _MicroSandboxAppState();
}

class _MicroSandboxAppState extends State<_MicroSandboxApp> {
  late final MicroContractBus _bus;
  late final MicroScope _scope;
  late final $LaunchpadTasksModuleFederation _federation;
  final List<MicroEvent> _eventsLog = [];
  bool _isDarkMode = false;
  late final TextEditingController _routeController;
  static const List<String> _quickRoutes = ['/tasks'];

  @override
  void initState() {
    super.initState();
    _routeController = TextEditingController(text: '/tasks');
    _bus = MicroContractBus();
    _scope = DefaultMicroScope(bus: _bus);
    _federation = $LaunchpadTasksModuleFederation(_scope);
    _federation.registerOnBus(_bus);

    _bus.on<MicroEvent>().listen((event) {
      if (mounted) {
        setState(() {
          _eventsLog.add(event);
        });
      }
    });
  }

  @override
  void dispose() {
    _routeController.dispose();
    _scope.dispose();
    _bus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _isDarkMode
        ? MfeDesignTokens.dark()
        : MfeDesignTokens.baseline();

    return Builder(
      builder: (outerContext) => MaterialApp(
        title: 'LaunchpadTasksModule Sandbox',
        theme: ThemeData(
          brightness: _isDarkMode ? Brightness.dark : Brightness.light,
          extensions: [tokens],
        ),
        home: Scaffold(
          appBar: AppBar(
            title: const Text(
              'LaunchpadTasksModule (launchpad_tasks) Sandbox Harness',
            ),
            actions: [
              IconButton(
                icon: Icon(_isDarkMode ? Icons.light_mode : Icons.dark_mode),
                tooltip: 'Toggle Theme',
                onPressed: () => setState(() => _isDarkMode = !_isDarkMode),
              ),
            ],
          ),
          body: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                color: tokens.surfaceSurface.color,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _routeController,
                            decoration: const InputDecoration(
                              labelText: 'Route URI',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.refresh),
                          label: const Text('Mount Route'),
                          onPressed: () => setState(() {}),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final route in _quickRoutes)
                          ActionChip(
                            avatar: const Icon(Icons.route, size: 16),
                            label: Text(route),
                            onPressed: () =>
                                setState(() => _routeController.text = route),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Builder(
                  builder: (routeContext) {
                    final path = _routeController.text.trim();
                    final page = _federation.buildPage(
                      RouteSettings(name: path),
                    );
                    final widget = switch (page) {
                      MicroPage<Object?>(:final child) => child,
                      MaterialPage<Object?>(:final child) => child,
                      _ => null,
                    };
                    if (widget == null) {
                      return Center(
                        child: Text(
                          'No route matches: $path',
                          style: TextStyle(
                            color: tokens.surfaceTextSecondary.color,
                          ),
                        ),
                      );
                    }
                    return widget;
                  },
                ),
              ),
              const Divider(height: 1),
              Container(
                height: 160,
                color: tokens.surfaceSurface.color,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      color: tokens.surfacePrimary.color.withValues(
                        alpha: 0.12,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'MicroContractBus Telemetry',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: tokens.surfaceTextPrimary.color,
                            ),
                          ),
                          Text(
                            '${_eventsLog.length} events',
                            style: TextStyle(
                              color: tokens.surfaceTextSecondary.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _eventsLog.isEmpty
                          ? Center(
                              child: Text(
                                'No contract events captured yet.',
                                style: TextStyle(
                                  color: tokens.surfaceTextSecondary.color,
                                ),
                              ),
                            )
                          : ListView.builder(
                              itemCount: _eventsLog.length,
                              itemBuilder: (context, index) {
                                final ev = _eventsLog[index];
                                return ListTile(
                                  dense: true,
                                  title: Text(ev.runtimeType.toString()),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        onGenerateRoute: (settings) =>
            _federation.buildPage(settings)?.createRoute(outerContext),
      ),
    );
  }
}
