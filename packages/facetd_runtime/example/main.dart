import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';

final class GreetingIntent implements MicroIntent {
  const GreetingIntent(this.name);

  final String name;
}

final class GreetingResult implements MicroResult {
  const GreetingResult(this.message);

  final String message;
}

Future<void> main() async {
  final bus = MicroContractBus();
  final rootScope = DefaultMicroScope(bus: bus)
    ..registerSingleton<String>('Hello');

  final subscription = bus
      .registerIntentHandler<GreetingIntent, GreetingResult>((
        GreetingIntent intent,
      ) async {
        final prefix = rootScope.get<String>();
        return MicroCompleted<GreetingResult>(
          GreetingResult('$prefix, ${intent.name}!'),
        );
      });

  final resolution = await bus.dispatch<GreetingIntent, GreetingResult>(
    const GreetingIntent('Facetd'),
  );

  switch (resolution) {
    case MicroCompleted<GreetingResult>(:final result):
      assert(result.message == 'Hello, Facetd!');
    case MicroCancelled<GreetingResult>():
    case MicroFaulted<GreetingResult>():
      assert(false, 'Expected GreetingIntent to complete');
  }

  subscription.cancel();
  await rootScope.dispose();
  bus.dispose();
}
