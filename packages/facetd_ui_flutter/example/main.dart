import 'dart:async';

import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_tokens_flutter/facetd_tokens_flutter.dart';
import 'package:facetd_ui/facetd_ui.dart';
import 'package:facetd_ui_flutter/facetd_ui_flutter.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const CounterFlutterApp());
}

final class CounterController extends FacetdViewController<int> {
  CounterController(FacetdViewContext context) : super(context, 0);

  void increment() => emit(state + 1);

  @override
  FacetdNode build(int state) {
    return FacetdScaffold(
      title: 'Facetd UI (Flutter)',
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

class CounterFlutterApp extends StatefulWidget {
  const CounterFlutterApp({super.key});

  @override
  State<CounterFlutterApp> createState() => _CounterFlutterAppState();
}

class _CounterFlutterAppState extends State<CounterFlutterApp> {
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
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: FacetdDesignTokens.baseline().toThemeData(),
      home: MicroBoundary(
        scope: _rootScope.createChildScope(),
        child: const FacetdFlutterViewHost<int>(
          controllerFactory: CounterController.new,
        ),
      ),
    );
  }
}
