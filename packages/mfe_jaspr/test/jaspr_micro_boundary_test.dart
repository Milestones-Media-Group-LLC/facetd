import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_test/jaspr_test.dart';
import 'package:mfe_jaspr/mfe_jaspr.dart';
import 'package:mfe_runtime/mfe_runtime.dart';

void main() {
  testComponents('traps a route-builder fault and recovers on retry', (
    tester,
  ) async {
    final bus = MicroContractBus();
    final scope = DefaultMicroScope(bus: bus);
    final reports = <MicroFaultReport>[];
    scope.registerSingleton<MicroFaultReporter>(
      _RecordingFaultReporter(reports),
    );
    var attempts = 0;

    tester.pumpComponent(
      JasprMicroBoundary(
        scope: scope,
        mfeId: 'catalog',
        routeName: '/catalog/product/:id',
        location: '/catalog/product/p-1',
        builder: (context) {
          attempts++;
          if (attempts == 1) throw StateError('boom');
          return const div([Component.text('recovered')]);
        },
      ),
    );

    expect(find.text('This section stopped working'), findsOneComponent);
    expect(find.text('recovered'), findsNothing);
    await Future<void>.delayed(Duration.zero);
    expect(reports, hasLength(1));
    expect(reports.single.mfeId, 'catalog');
    expect(reports.single.route, '/catalog/product/:id');
    expect(reports.single.location, '/catalog/product/p-1');
    expect(reports.single.retryCount, 0);

    await tester.click(find.tag('button'));
    expect(find.text('recovered'), findsOneComponent);
    expect(reports, hasLength(1));
  });

  testComponents('disposes the route scope when the boundary unmounts', (
    tester,
  ) async {
    final bus = MicroContractBus();
    final scope = DefaultMicroScope(bus: bus);
    var disposed = false;
    scope.onDispose(() {
      disposed = true;
    });

    tester.pumpComponent(_BoundaryHarness(scope: scope));
    expect(find.text('alive'), findsOneComponent);
    expect(disposed, isFalse);

    await tester.click(find.tag('button'));
    expect(find.text('alive'), findsNothing);
    expect(disposed, isTrue);
    expect(scope.isDisposed, isTrue);
  });
}

class _BoundaryHarness extends StatefulComponent {
  final MicroScope scope;

  const _BoundaryHarness({required this.scope});

  @override
  State<_BoundaryHarness> createState() => _BoundaryHarnessState();
}

class _BoundaryHarnessState extends State<_BoundaryHarness> {
  bool _show = true;

  @override
  Component build(BuildContext context) {
    return div([
      button(
        const [Component.text('Hide')],
        type: ButtonType.button,
        onClick: () => setState(() => _show = false),
      ),
      if (_show)
        JasprMicroBoundary(
          scope: component.scope,
          builder: (context) => const div([Component.text('alive')]),
        ),
    ]);
  }
}

class _RecordingFaultReporter implements MicroFaultReporter {
  final List<MicroFaultReport> reports;
  _RecordingFaultReporter(this.reports);

  @override
  void report(MicroFaultReport report) {
    reports.add(report);
  }
}
