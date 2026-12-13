import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';
import 'package:test/test.dart';

final class _Intent implements MicroIntent {
  const _Intent();
}

final class _Result implements MicroResult {
  const _Result();
}

final class _Event implements MicroEvent {
  const _Event();
}

void main() {
  test('typed bus dispatch and events are isolated per host', () async {
    final first = MicroContractBus();
    final second = MicroContractBus();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    final subscription = first.registerIntentHandler<_Intent, _Result>(
      (_) async => const MicroCompleted<_Result>(_Result()),
    );
    expect(
      await first.dispatch<_Intent, _Result>(const _Intent()),
      isA<MicroCompleted<_Result>>(),
    );
    expect(second.hasHandler<_Intent>(), isFalse);
    final event = first.on<_Event>().first;
    first.fireEvent(const _Event());
    expect(await event, isA<_Event>());
    subscription.cancel();
    expect(first.hasHandler<_Intent>(), isFalse);
  });

  test('composite scope precedence and LIFO disposal', () async {
    final bus = MicroContractBus();
    addTearDown(bus.dispose);
    final root = DefaultMicroScope(bus: bus)..registerSingleton<String>('root');
    final module = root.createChildScope()..registerSingleton<String>('module');
    final mount = root.createChildScope()..registerSingleton<String>('mount');
    final route = module.createChildScope();
    final composite = CompositeMicroScope(local: route, overrides: [mount]);
    expect(composite.get<String>(), 'mount');
    composite.registerSingleton<String>('route');
    expect(composite.get<String>(), 'route');
    final calls = <int>[];
    composite.onDispose(() => calls.add(1));
    composite.onDispose(() => calls.add(2));
    await composite.dispose();
    expect(calls, [2, 1]);
    expect(mount.isDisposed, isFalse);
    expect(module.isDisposed, isFalse);
    await mount.dispose();
    await module.dispose();
    await root.dispose();
  });

  test(
    'DAG pool shares only within one host and reference-counts leases',
    () async {
      final bus = MicroContractBus();
      final otherBus = MicroContractBus();
      addTearDown(bus.dispose);
      addTearDown(otherBus.dispose);
      final root = DefaultMicroScope(bus: bus);
      final otherRoot = DefaultMicroScope(bus: otherBus);
      final pool = DagScopePool(rootScope: root);
      final otherPool = DagScopePool(rootScope: otherRoot);
      const key = NodeKey('mount', 'shell');
      const nodes = [DagScopeNode(key: key)];
      final first = pool.acquire(nodes).single;
      expect(pool.acquire(nodes).single, same(first));
      expect(otherPool.acquire(nodes).single, isNot(same(first)));
      pool.release([key]);
      expect(first.isDisposed, isFalse);
      pool.release([key]);
      expect(first.isDisposed, isTrue);
      expect(pool.activeScopeCount, 0);
      await pool.dispose();
      await otherPool.dispose();
      await root.dispose();
      await otherRoot.dispose();
    },
  );
}
