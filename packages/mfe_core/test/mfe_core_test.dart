import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:mfe_annotations/mfe_annotations.dart';

class TestIntent implements MicroIntent {}

class TestResult implements MicroResult {}

class TestEvent implements MicroEvent {}

void main() {
  group('MicroContractBus', () {
    late MicroContractBus bus;

    setUp(() {
      bus = MicroContractBus();
    });

    tearDown(() {
      bus.dispose();
    });

    test('registers and dispatches intent', () async {
      bus.registerIntentHandler<TestIntent, TestResult>((intent) async {
        return MicroCompleted(TestResult());
      });

      final resolution = await bus.dispatch<TestIntent, TestResult>(
        TestIntent(),
      );
      expect(resolution, isA<MicroCompleted<TestResult>>());
    });

    test('throws StateError if handler already registered', () {
      bus.registerIntentHandler<TestIntent, TestResult>(
        (intent) async => MicroCompleted(TestResult()),
      );
      expect(
        () => bus.registerIntentHandler<TestIntent, TestResult>(
          (intent) async => MicroCompleted(TestResult()),
        ),
        throwsStateError,
      );
    });

    test('throws StateError if dispatching without handler', () async {
      expect(
        () => bus.dispatch<TestIntent, TestResult>(TestIntent()),
        throwsStateError,
      );
    });

    test('broadcasts events', () async {
      final events = <TestEvent>[];
      bus.on<TestEvent>().listen(events.add);

      bus.fireEvent(TestEvent());
      bus.fireEvent(TestEvent());

      await Future<void>.delayed(Duration.zero);
      expect(events.length, 2);
    });
  });

  group('DefaultMicroScope', () {
    test('executes disposers in LIFO order', () async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      final order = <int>[];

      scope.onDispose(() => order.add(1));
      scope.onDispose(() => order.add(2));
      scope.onDispose(() => order.add(3));

      await scope.dispose();
      expect(order, [3, 2, 1]);
    });
  });

  group('MicroBoundary', () {
    testWidgets('renders child normally if no error', (tester) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);

      await tester.pumpWidget(
        MaterialApp(
          home: MicroBoundary<TestIntent, TestResult>(
            scope: scope,
            child: const Text('Hello, MFE!'),
          ),
        ),
      );

      expect(find.text('Hello, MFE!'), findsOneWidget);
    });

    testWidgets(
      'traps exception and shows fallback UI without crashing MaterialApp',
      (tester) async {
        final bus = MicroContractBus();
        final scope = DefaultMicroScope(bus: bus);

        final originalOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          // Ignore the intentional error
          if (details.exception is Exception &&
              details.exception.toString().contains('Intentional Crash')) {
            return;
          }
          originalOnError?.call(details);
        };

        await tester.pumpWidget(
          MaterialApp(
            home: MicroBoundary<TestIntent, TestResult>(
              scope: scope,
              child: Builder(
                builder: (context) {
                  throw Exception('Intentional Crash');
                },
              ),
            ),
          ),
        );

        FlutterError.onError = originalOnError;

        await tester.pumpAndSettle();

        expect(find.text('MicroFrontend Error'), findsOneWidget);
        expect(find.text('Exception: Intentional Crash'), findsOneWidget);
      },
    );
  });
}
