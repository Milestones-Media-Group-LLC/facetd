import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_runtime/facetd_runtime.dart' show FakeFacetdClock;

class _StubModule extends MicroAppModule {
  @override
  void registerOnBus(MicroContractBus bus) {}
}

void main() {
  group('FacetdChunkInstallProgress', () {
    test('computes fraction only when totalBytes is positive', () {
      const unknownTotal = FacetdChunkInstallProgress(
        mfeId: 'shop',
        status: FacetdChunkStatus.installing,
        bytesDownloaded: 50,
      );
      expect(unknownTotal.fraction, isNull);

      const halfDone = FacetdChunkInstallProgress(
        mfeId: 'shop',
        status: FacetdChunkStatus.installing,
        bytesDownloaded: 50,
        totalBytes: 100,
      );
      expect(halfDone.fraction, 0.5);
    });

    test('supports value equality, hashCode, and toString', () {
      const a = FacetdChunkInstallProgress(
        mfeId: 'shop',
        status: FacetdChunkStatus.installed,
        bytesDownloaded: 100,
        totalBytes: 100,
      );
      const b = FacetdChunkInstallProgress(
        mfeId: 'shop',
        status: FacetdChunkStatus.installed,
        bytesDownloaded: 100,
        totalBytes: 100,
      );
      const c = FacetdChunkInstallProgress(
        mfeId: 'cart',
        status: FacetdChunkStatus.installed,
        bytesDownloaded: 100,
        totalBytes: 100,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect(a.toString(), contains('mfeId: shop'));
      expect(a.toString(), contains('status: FacetdChunkStatus.installed'));
    });
  });

  group('NoOpChunkInstaller', () {
    late NoOpChunkInstaller installer;

    setUp(() {
      installer = NoOpChunkInstaller();
    });

    tearDown(() {
      installer.dispose();
    });

    test('tracks status transitions and broadcasts progress', () async {
      expect(installer.statusOf('shop'), FacetdChunkStatus.notInstalled);
      expect(installer.statusOf('cart'), FacetdChunkStatus.notInstalled);

      final events = <FacetdChunkInstallProgress>[];
      final sub = installer.progressOf('shop').listen(events.add);
      addTearDown(sub.cancel);

      await installer.installChunk('shop');
      expect(installer.statusOf('shop'), FacetdChunkStatus.installed);
      expect(installer.statusOf('cart'), FacetdChunkStatus.notInstalled);

      // Repeated install when already installed is idempotent.
      await installer.installChunk('shop');
      expect(installer.statusOf('shop'), FacetdChunkStatus.installed);

      await installer.uninstallChunk('shop');
      expect(installer.statusOf('shop'), FacetdChunkStatus.notInstalled);

      expect(events, const <FacetdChunkInstallProgress>[
        FacetdChunkInstallProgress(
          mfeId: 'shop',
          status: FacetdChunkStatus.installed,
        ),
        FacetdChunkInstallProgress(
          mfeId: 'shop',
          status: FacetdChunkStatus.notInstalled,
        ),
      ]);
      expect(events.first.fraction, isNull);
    });

    test('closes streams and throws StateError after dispose', () async {
      var done = false;
      final sub = installer
          .progressOf('shop')
          .listen((_) {}, onDone: () => done = true);
      addTearDown(sub.cancel);

      installer.dispose();
      // Idempotent second dispose.
      installer.dispose();

      await pumpEventQueue();
      expect(done, isTrue);

      expect(() => installer.statusOf('shop'), throwsStateError);
      expect(() => installer.progressOf('shop'), throwsStateError);
      await expectLater(installer.installChunk('shop'), throwsStateError);
      await expectLater(installer.uninstallChunk('shop'), throwsStateError);
    });
  });

  group('AndroidDeferredComponentInstaller', () {
    test('maps componentNames and falls back to mfeId', () async {
      final installedComponents = <String>[];
      final uninstalledComponents = <String>[];

      final installer = AndroidDeferredComponentInstaller(
        componentNames: const <String, String>{'shop': 'shop_feature'},
        installComponent: (name) async => installedComponents.add(name),
        uninstallComponent: (name) async => uninstalledComponents.add(name),
      );
      addTearDown(installer.dispose);

      await installer.installChunk('shop');
      await installer.installChunk('cart');
      await installer.uninstallChunk('shop');
      await installer.uninstallChunk('cart');

      expect(installedComponents, <String>['shop_feature', 'cart']);
      expect(uninstalledComponents, <String>['shop_feature', 'cart']);
    });

    test(
      'deduplicates concurrent installs and short-circuits installed',
      () async {
        final completer = Completer<void>();
        var installCalls = 0;

        final installer = AndroidDeferredComponentInstaller(
          installComponent: (_) {
            installCalls++;
            return completer.future;
          },
          uninstallComponent: (_) async {},
        );
        addTearDown(installer.dispose);

        final events = <FacetdChunkInstallProgress>[];
        final sub = installer.progressOf('shop').listen(events.add);
        addTearDown(sub.cancel);

        final first = installer.installChunk('shop');
        final second = installer.installChunk('shop');

        expect(identical(first, second), isTrue);
        expect(installCalls, 1);
        expect(installer.statusOf('shop'), FacetdChunkStatus.installing);

        completer.complete();
        await Future.wait(<Future<void>>[first, second]);

        expect(installer.statusOf('shop'), FacetdChunkStatus.installed);

        // Short-circuits when already installed.
        await installer.installChunk('shop');
        expect(installCalls, 1);

        expect(events, const <FacetdChunkInstallProgress>[
          FacetdChunkInstallProgress(
            mfeId: 'shop',
            status: FacetdChunkStatus.installing,
          ),
          FacetdChunkInstallProgress(
            mfeId: 'shop',
            status: FacetdChunkStatus.installed,
          ),
        ]);
      },
    );

    test('emits failed progress on error and recovers on retry', () async {
      var attempt = 0;
      final failure = StateError('play store unavailable');

      final installer = AndroidDeferredComponentInstaller(
        installComponent: (_) async {
          attempt++;
          if (attempt == 1) throw failure;
        },
        uninstallComponent: (_) async {},
      );
      addTearDown(installer.dispose);

      final events = <FacetdChunkInstallProgress>[];
      final sub = installer.progressOf('shop').listen(events.add);
      addTearDown(sub.cancel);

      await expectLater(installer.installChunk('shop'), throwsA(same(failure)));
      expect(installer.statusOf('shop'), FacetdChunkStatus.failed);

      await installer.installChunk('shop');
      expect(installer.statusOf('shop'), FacetdChunkStatus.installed);

      expect(events, <FacetdChunkInstallProgress>[
        const FacetdChunkInstallProgress(
          mfeId: 'shop',
          status: FacetdChunkStatus.installing,
        ),
        FacetdChunkInstallProgress(
          mfeId: 'shop',
          status: FacetdChunkStatus.failed,
          error: failure,
        ),
        const FacetdChunkInstallProgress(
          mfeId: 'shop',
          status: FacetdChunkStatus.installing,
        ),
        const FacetdChunkInstallProgress(
          mfeId: 'shop',
          status: FacetdChunkStatus.installed,
        ),
      ]);
    });

    test(
      'uninstallChunk resets status to notInstalled and emits progress',
      () async {
        final uninstalled = <String>[];
        final installer = AndroidDeferredComponentInstaller(
          componentNames: const <String, String>{'shop': 'shop_comp'},
          installComponent: (_) async {},
          uninstallComponent: (name) async => uninstalled.add(name),
        );
        addTearDown(installer.dispose);

        final events = <FacetdChunkInstallProgress>[];
        final sub = installer.progressOf('shop').listen(events.add);
        addTearDown(sub.cancel);

        await installer.installChunk('shop');
        expect(installer.statusOf('shop'), FacetdChunkStatus.installed);

        await installer.uninstallChunk('shop');
        expect(uninstalled, <String>['shop_comp']);
        expect(installer.statusOf('shop'), FacetdChunkStatus.notInstalled);

        expect(events.map((e) => e.status).toList(), const <FacetdChunkStatus>[
          FacetdChunkStatus.installing,
          FacetdChunkStatus.installed,
          FacetdChunkStatus.notInstalled,
        ]);
      },
    );

    test('throws StateError on any use after dispose', () async {
      final installer = AndroidDeferredComponentInstaller(
        installComponent: (_) async {},
        uninstallComponent: (_) async {},
      );

      var done = false;
      final sub = installer
          .progressOf('shop')
          .listen((_) {}, onDone: () => done = true);
      addTearDown(sub.cancel);

      installer.dispose();
      installer.dispose();

      await pumpEventQueue();
      expect(done, isTrue);

      expect(() => installer.statusOf('shop'), throwsStateError);
      expect(() => installer.progressOf('shop'), throwsStateError);
      await expectLater(installer.installChunk('shop'), throwsStateError);
      await expectLater(installer.uninstallChunk('shop'), throwsStateError);
    });
  });

  group('wrapWithChunkInstaller + FacetdLoader', () {
    test('retries transient installChunk failure with backoff and skips loadLibrary until install succeeds', () {
      fakeAsync((async) {
        var installCalls = 0;
        var loadLibraryCalls = 0;

        final installer = AndroidDeferredComponentInstaller(
          installComponent: (_) async {
            installCalls++;
            if (installCalls == 1) {
              throw StateError('transient chunk error');
            }
          },
          uninstallComponent: (_) async {},
        );

        final progressStatuses = <FacetdChunkStatus>[];
        final sub = installer
            .progressOf('shop')
            .listen((event) => progressStatuses.add(event.status));

        final FacetdLibraryLoader wrappedLoad = wrapWithChunkInstaller(
          mfeId: 'shop',
          installer: installer,
          loadLibrary: () async {
            loadLibraryCalls++;
          },
        );

        final clock = FakeFacetdClock(DateTime.utc(2026));
        final loader = FacetdLoader(
          ensureLoaded: (_) async {
            await wrappedLoad();
            return _StubModule();
          },
          clock: clock,
          backoff: const <Duration>[Duration(seconds: 1)],
          maxAttempts: 3,
        );

        var completed = false;
        unawaited(loader.load('shop').then((_) => completed = true));
        async.flushMicrotasks();

        expect(installCalls, 1);
        expect(loadLibraryCalls, 0);
        expect(completed, isFalse);
        expect(installer.statusOf('shop'), FacetdChunkStatus.failed);
        expect(loader.stateOf('shop').value, isA<FacetdLoadFailed>());
        expect(loader.autoRetryPending('shop'), isTrue);

        async.elapse(const Duration(milliseconds: 999));
        expect(installCalls, 1);
        expect(loadLibraryCalls, 0);

        async.elapse(const Duration(milliseconds: 1));
        expect(installCalls, 2);
        expect(loadLibraryCalls, 1);
        expect(completed, isTrue);
        expect(installer.statusOf('shop'), FacetdChunkStatus.installed);
        expect(loader.stateOf('shop').value, isA<FacetdLoaded>());
        expect(progressStatuses, const <FacetdChunkStatus>[
          FacetdChunkStatus.installing,
          FacetdChunkStatus.failed,
          FacetdChunkStatus.installing,
          FacetdChunkStatus.installed,
        ]);

        sub.cancel();
        loader.dispose();
        installer.dispose();
      });
    });
  });
}
