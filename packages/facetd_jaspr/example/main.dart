import 'dart:async';

import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';

void main() {
  Jaspr.initializeApp();
  runApp(const Document(title: 'Facetd Jaspr', body: NotesJasprApp()));
}

class NotesJasprApp extends StatefulComponent {
  const NotesJasprApp({super.key});

  @override
  State<NotesJasprApp> createState() => _NotesJasprAppState();
}

class _NotesJasprAppState extends State<NotesJasprApp> {
  late final MicroContractBus _bus;
  late final DefaultMicroScope _rootScope;
  late final JasprMicroApp _app;

  @override
  void initState() {
    super.initState();
    _bus = MicroContractBus();
    _rootScope = DefaultMicroScope(bus: _bus);
    _app = JasprMicroApp(
      bus: _bus,
      rootScope: _rootScope,
      host: const FacetdGraphDescriptor(
        mfeId: 'host',
        moduleUri: 'package:facetd_jaspr_example/main.dart',
        nodes: <MicroNodeSpec>[
          PageNodeSpec(id: 'home', segments: <PathSegment>[]),
        ],
      ),
      modules: const <FacetdGraphDescriptor>[],
      addressBindings: const <String, String>{},
      hostBuilders: <String, JasprRouteBuilder>{
        'home': (BuildContext context, Map<String, Object?> params) {
          return JasprMicroBoundary(
            scope: _rootScope.createChildScope(),
            mfeId: 'host',
            routeName: '/',
            builder: (BuildContext context) =>
                const div(<Component>[Component.text('Facetd Jaspr Host')]),
          );
        },
      },
      loaders: const <String, JasprLibraryLoader>{},
      moduleBuilders: const <String, JasprModuleBuilder>{},
    );
  }

  @override
  void dispose() {
    unawaited(_app.registry.dispose());
    _bus.dispose();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    return JasprMicroRouter(app: _app);
  }
}
