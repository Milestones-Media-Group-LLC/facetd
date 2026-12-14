import 'dart:async';

import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const NotesHostApp());
}

class NotesHostApp extends StatefulWidget {
  const NotesHostApp({super.key});

  @override
  State<NotesHostApp> createState() => _NotesHostAppState();
}

class _NotesHostAppState extends State<NotesHostApp> {
  late final MicroContractBus _bus;
  late final DefaultMicroScope _rootScope;
  late final MicroApp _app;

  @override
  void initState() {
    super.initState();
    _bus = MicroContractBus();
    _rootScope = DefaultMicroScope(bus: _bus);
    _app = MicroApp(
      bus: _bus,
      rootScope: _rootScope,
      host: const FacetdGraphDescriptor(
        mfeId: 'host',
        moduleUri: 'package:facetd_flutter_example/main.dart',
        nodes: <MicroNodeSpec>[
          PageNodeSpec(id: 'home', segments: <PathSegment>[]),
        ],
      ),
      modules: const <FacetdGraphDescriptor>[],
      addressBindings: const <String, String>{},
      hostBuilders: <String, MicroRouteBuilder>{
        'home': (BuildContext context, Map<String, Object?> params) {
          return MicroBoundary<MicroIntent, MicroResult>(
            scope: _rootScope.createChildScope(),
            mfeId: 'host',
            routeName: '/',
            child: const Scaffold(
              body: Center(child: Text('Facetd Flutter Host')),
            ),
          );
        },
      },
      loaders: const <String, FacetdLibraryLoader>{},
      moduleBuilders: const <String, FacetdModuleBuilder>{},
    );
  }

  @override
  void dispose() {
    unawaited(_app.registry.dispose());
    _bus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: MicroRouterConfig(registry: _app.registry),
    );
  }
}
