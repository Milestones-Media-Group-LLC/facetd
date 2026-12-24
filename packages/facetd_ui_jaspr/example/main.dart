import 'dart:async';

import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:facetd_tokens_jaspr/facetd_tokens_jaspr.dart';
import 'package:facetd_ui/facetd_ui.dart';
import 'package:facetd_ui_jaspr/facetd_ui_jaspr.dart';
import 'package:jaspr/server.dart';

void main() {
  Jaspr.initializeApp();
  runApp(
    Document(
      lang: 'en',
      title: 'Facetd UI (Jaspr)',
      head: <Component>[facetdUiStyleElement()],
      body: const CounterJasprApp(),
    ),
  );
}

final class CounterController extends FacetdViewController<int> {
  CounterController(FacetdViewContext context) : super(context, 0);

  void increment() => emit(state + 1);

  @override
  FacetdNode build(int state) {
    return FacetdScaffold(
      title: 'Facetd UI (Jaspr)',
      body: FacetdCenteredContainer(
        padding: FacetdSpacingRole.md,
        child: FacetdCard(
          child: FacetdColumn(
            gap: FacetdSpacingRole.sm,
            children: <FacetdNode>[
              FacetdText(
                'Count: $state',
                typography: FacetdTypographyRole.headingMd,
              ),
              FacetdButton(
                label: 'Increment',
                icon: FacetdIcon.add,
                onPressed: increment,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CounterJasprApp extends StatefulComponent {
  const CounterJasprApp({super.key});

  @override
  State<CounterJasprApp> createState() => _CounterJasprAppState();
}

class _CounterJasprAppState extends State<CounterJasprApp> {
  late final MicroContractBus _bus;
  late final DefaultMicroScope _rootScope;

  @override
  void initState() {
    super.initState();
    _bus = MicroContractBus();
    _rootScope = DefaultMicroScope(bus: _bus);
  }

  @override
  void dispose() {
    unawaited(_rootScope.dispose());
    _bus.dispose();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    return FacetdJasprThemeProvider(
      tokens: FacetdCssDesignTokens.baseline(),
      child: JasprMicroBoundary(
        scope: _rootScope.createChildScope(),
        builder: (BuildContext context) => const FacetdJasprViewHost<int>(
          controllerFactory: CounterController.new,
        ),
      ),
    );
  }
}
