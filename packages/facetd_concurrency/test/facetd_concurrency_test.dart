import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_concurrency/facetd_concurrency.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

class _TestHeadlessModule extends HeadlessMicroModule {
  bool initialized = false;

  _TestHeadlessModule(MicroScope scope, {super.isolateManager})
    : super(scope: scope);

  @override
  String get moduleId => 'test_headless';

  @override
  Future<void> onInitialize() async {
    initialized = true;
  }

  @override
  void registerOnBus(MicroContractBus bus) {}

  static int _double(int v) => v * 2;

  Future<int> computeDouble(int value) {
    return runInBackground(_double, value);
  }
}

void main() {
  group('TransferableDataEnvelope', () {
    test('serializes and materializes bytes correctly', () {
      final inputBytes = Uint8List.fromList([1, 2, 3, 4, 5]);
      final envelope = TransferableDataEnvelope.fromBytes(
        inputBytes,
        metadata: {'version': '1'},
      );

      expect(envelope.contentType, 'application/octet-stream');
      expect(envelope.metadata['version'], '1');

      final materialized = envelope.materializeBytes();
      expect(materialized, equals(inputBytes));
    });

    test('can be materialized repeatedly without consuming the payload twice', () {
      final envelope = TransferableDataEnvelope.fromMap({'id': 'abc', 'n': 1});
      expect(envelope.isMaterialized, isFalse);

      final first = envelope.materializeBytes();
      expect(envelope.isMaterialized, isTrue);
      final second = envelope.materializeBytes();
      expect(second, same(first));

      // Dependent decoders keep working after the bytes were already consumed.
      expect(envelope.materializeJson()['id'], 'abc');
      expect(envelope.materializeString(), '{"id":"abc","n":1}');
    });

    test('serializes and materializes JSON map correctly', () {
      final data = {'id': 'item-123', 'price': 49.99, 'active': true};
      final envelope = TransferableDataEnvelope.fromMap(data);

      expect(envelope.contentType, 'application/json');
      final result = envelope.materializeJson();
      expect(result['id'], 'item-123');
      expect(result['price'], 49.99);
      expect(result['active'], true);
    });

    test('serializes and materializes String correctly', () {
      const text = 'Hello Zero-Copy World';
      final envelope = TransferableDataEnvelope.fromString(text);

      expect(envelope.contentType, 'text/plain');
      expect(envelope.materializeString(), text);
    });
  });

  group('IsolateManager', () {
    test('computes tasks in background isolate', () async {
      final manager = IsolateManager.instance;
      final result = await manager.computeTask((int val) => val * 10, 42);
      expect(result, 420);
    });

    test('computes a real SHA-256 digest in isolate', () async {
      final manager = IsolateManager.instance;
      final data = Uint8List.fromList('abc'.codeUnits);
      final checksum1 = await manager.computeSha256Checksum(data);
      final checksum2 = await manager.computeSha256Checksum(data);

      expect(
        checksum1,
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(checksum1, equals(checksum2));
    });

    test('computes deterministic FNV-1a hash in isolate', () async {
      final manager = IsolateManager.instance;
      final hash = await manager.computeFnv1aHash(
        Uint8List.fromList('a'.codeUnits),
      );
      expect(hash, 'e40c292c');
      expect(await manager.computeFnv1aHash(Uint8List(0)), '811c9dc5');
    });
  });

  group('HeadlessMicroModule', () {
    test('initializes and executes background task', () async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      final module = _TestHeadlessModule(scope);

      await module.onInitialize();
      expect(module.initialized, isTrue);

      final result = await module.computeDouble(21);
      expect(result, 42);

      await scope.dispose();
      bus.dispose();
    });
  });

  group('IsolateManager.inline()', () {
    test('executes computeTask inline without spawning an isolate', () async {
      final manager = IsolateManager.inline();
      var captured = 0;

      final result = await manager.computeTask((int delta) {
        captured += delta;
        return captured * 2;
      }, 21);

      expect(captured, 21);
      expect(result, 42);
    });

    test('runs dispatchZeroCopy inline and returns envelope', () async {
      final manager = IsolateManager.inline();
      final input = TransferableDataEnvelope.fromMap({'step': 'raw'});

      final output = await manager.dispatchZeroCopy((env) {
        final payload = env.materializeJson();
        return TransferableDataEnvelope.fromMap({
          ...payload,
          'processed': true,
        });
      }, input);

      expect(output.materializeJson(), {'step': 'raw', 'processed': true});
    });

    test('computes deterministic SHA-256 and FNV-1a digests inline', () async {
      final manager = IsolateManager.inline();

      expect(
        await manager.computeSha256Checksum(
          Uint8List.fromList('abc'.codeUnits),
        ),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        await manager.computeFnv1aHash(Uint8List.fromList('a'.codeUnits)),
        'e40c292c',
      );
    });

    test('rejects returned Future on synchronous callback exception', () async {
      final manager = IsolateManager.inline();

      await expectLater(
        manager.computeTask<int, int>((_) => throw StateError('boom'), 1),
        throwsStateError,
      );
    });

    test('drives HeadlessMicroModule.runInBackground inline', () async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      var ranInline = false;
      final module = _TestHeadlessModule(
        scope,
        isolateManager: IsolateManager.inline(),
      );

      final result = await module.runInBackground((int v) {
        ranInline = true;
        return v + 1;
      }, 41);

      expect(ranInline, isTrue);
      expect(result, 42);

      await scope.dispose();
      bus.dispose();
    });
  });
}
