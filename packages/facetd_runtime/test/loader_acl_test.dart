import 'dart:async';

import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';
import 'package:test/test.dart';

final class _Intent implements MicroIntent {
  const _Intent();
}

final class _Result implements MicroResult {
  const _Result();
}

void main() {
  test(
    'explicit deny overrides grants and mutation notifies per host',
    () async {
      final controller = RuntimeCapabilityGrantController();
      final other = RuntimeCapabilityGrantController();
      addTearDown(controller.dispose);
      addTearDown(other.dispose);
      final bus = MicroContractBus();
      addTearDown(bus.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);
      bus.addInterceptor(
        RuntimeCapabilityBusInterceptor(
          controller: controller,
          requiredCaps: const {
            _Intent: {'review'},
          },
        ),
      );
      bus.registerIntentHandler<_Intent, _Result>(
        (_) async => const MicroCompleted<_Result>(_Result()),
      );
      await expectLater(
        bus.dispatch<_Intent, _Result>(const _Intent()),
        throwsStateError,
      );
      controller.grant('review');
      expect(
        await bus.dispatch<_Intent, _Result>(const _Intent()),
        isA<MicroCompleted<_Result>>(),
      );
      controller.deny('review');
      await expectLater(
        bus.dispatch<_Intent, _Result>(const _Intent()),
        throwsStateError,
      );
      controller.allow('review');
      expect(
        await bus.dispatch<_Intent, _Result>(const _Intent()),
        isA<MicroCompleted<_Result>>(),
      );
      expect(other.value.caps, isEmpty);
      expect(notifications, 3);
    },
  );

  test('loader shares one in-flight load and preserves typed result', () async {
    final pending = Completer<String>();
    var attempts = 0;
    final loader = RuntimeFacetdLoader<String>(
      ensureLoaded: (_) {
        attempts++;
        return pending.future;
      },
    );
    addTearDown(loader.dispose);
    final first = loader.load('review');
    final second = loader.load('review');
    expect(attempts, 1);
    expect(loader.stateOf('review').value, isA<FacetdLoading>());
    pending.complete('loaded-module');
    await Future.wait([first, second]);
    final state = loader.stateOf('review').value;
    expect(state, isA<FacetdLoaded<String>>());
    expect((state as FacetdLoaded<String>).module, 'loaded-module');
    await loader.load('review');
    expect(attempts, 1);
  });

  test('incompatible contract fails closed without retries', () async {
    var attempts = 0;
    final loader = RuntimeFacetdLoader<String>(
      ensureLoaded: (_) async {
        attempts++;
        throw const FacetdIncompatibleContractException(
          'review',
          'workspace',
          '^2.0.0',
          '1.0.0',
        );
      },
    );
    addTearDown(loader.dispose);
    await expectLater(
      loader.load('review'),
      throwsA(isA<FacetdIncompatibleContractException>()),
    );
    expect(attempts, 1);
    expect(loader.autoRetryPending('review'), isFalse);
  });
}
