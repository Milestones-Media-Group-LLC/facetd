import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_core/mfe_core.dart';

class _StubModule extends MicroAppModule {
  @override
  void registerOnBus(MicroContractBus bus) {}
}

void main() {
  group('MfeChunkInstallProgress', () {
    test('computes fraction only when totalBytes is positive', () {
      const unknownTotal = MfeChunkInstallProgress(
        mfeId: 'shop',
        status: MfeChunkStatus.installing,
        bytesDownloaded: 50,
      );
      expect(unknownTotal.fraction, isNull);

      const halfDone = MfeChunkInstallProgress(
        mfeId: 'shop',
        status: MfeChunkStatus.installing,
        bytesDownloaded: 50,
        totalBytes: 100,
      );
      expect(halfDone.fraction, 0.5);
    });

    test('supports value equality, hashCode, and toString', () {
      const a = MfeChunkInstallProgress(
        mfeId: 'shop',
        status: MfeChunkStatus.installed,
        bytesDownloaded: 100,
        totalBytes: 100,
      );
      const b = MfeChunkInstallProgress(
        mfeId: 'shop',
        status: MfeChunkStatus.installed,
        bytesDownloaded: 100,
        totalBytes: 100,
      );
      const c = MfeChunkInstallProgress(
        mfeId: 'cart',
        status: MfeChunkStatus.installed,
        bytesDownloaded: 100,
        totalBytes: 100,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect(a.toString(), contains('mfeId: shop'));
      expect(a.toString(), contains('status: MfeChunkStatus.installed'));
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
      expect(installer.statusOf('shop'), MfeChunkStatus.notInstalled);
      expect(installer.statusOf('cart'), MfeChunkStatus.notInstalled);

      final events = <MfeChunkInstallProgress>[];
      final sub = installer.progressOf('shop').listen(events.add);
      addTearDown(sub.cancel);

      await installer.installChunk('shop');
      expect(installer.statusOf('shop'), MfeChunkStatus.installed);
      expect(installer.statusOf('cart'), MfeChunkStatus.notInstalled);

      // Repeated install when already installed is idempotent.
      await installer.installChunk('shop');
      expect(installer.statusOf('shop'), MfeChunkStatus.installed);

      await installer.uninstallChunk('shop');
      expect(installer.statusOf('shop'), MfeChunkStatus.notInstalled);

      expect(events, const <MfeChunkInstallProgress>[
        MfeChunkInstallProgress(
          mfeId: 'shop',
          status: MfeChunkStatus.installed,
        ),
        MfeChunkInstallProgress(
          mfeId: 'shop',
          status: MfeChunkStatus.notInstalled,
        ),
      ]);
      expect(events.first.fraction, isNull);
    });

    test('closes streams and throws StateError after dispose', () async {
      var done = false;
      final sub = installer.progressOf('shop').listen(
        (_) {},
        onDone: () => done = true,
      );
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

    test('deduplicates concurrent installs and short-circuits installed', () async {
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

      final events = <MfeChunkInstallProgress>[];
      final sub = installer.progressOf('shop').listen(events.add);
      addTearDown(sub.cancel);

      final first = installer.installChunk('shop');
      final second = installer.installChunk('shop');

      expect(identical(first, second), isTrue);
      expect(installCalls, 1);
      expect(installer.statusOf('shop'), MfeChunkStatus.installing);

      completer.complete();
      await Future.wait(<Future<void>>[first, second]);

      expect(installer.statusOf('shop'), MfeChunkStatus.installed);

      // Short-circuits when already installed.
      await installer.installChunk('shop');
      expect(installCalls, 1);

      expect(events, const <MfeChunkInstallProgress>[
        MfeChunkInstallProgress(
          mfeId: 'shop',
          status: MfeChunkStatus.installing,
        ),
        MfeChunkInstallProgress(
          mfeId: 'shop',
          status: MfeChunkStatus.installed,
        ),
      ]);
    });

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

      final events = <MfeChunkInstallProgress>[];
      final sub = installer.progressOf('shop').listen(events.add);
      addTearDown(sub.cancel);

      await expectLater(installer.installChunk('shop'), throwsA(same(failure)));
      expect(installer.statusOf('shop'), MfeChunkStatus.failed);

      await installer.installChunk('shop');
      expect(installer.statusOf('shop'), MfeChunkStatus.installed);

      expect(events, <MfeChunkInstallProgress>[
        const MfeChunkInstallProgress(
          mfeId: 'shop',
          status: MfeChunkStatus.installing,
        ),
        MfeChunkInstallProgress(
          mfeId: 'shop',
          status: MfeChunkStatus.failed,
          error: failure,
        ),
        const MfeChunkInstallProgress(
          mfeId: 'shop',
          status: MfeChunkStatus.installing,
        ),
        const MfeChunkInstallProgress(
          mfeId: 'shop',
          status: MfeChunkStatus.installed,
        ),
      ]);
    });

    test('uninstallChunk resets status to notInstalled and emits progress', () async {
      final uninstalled = <String>[];
      final installer = AndroidDeferredComponentInstaller(
        componentNames: const <String, String>{'shop': 'shop_comp'},
        installComponent: (_) async {},
        uninstallComponent: (name) async => uninstalled.add(name),
      );
      addTearDown(installer.dispose);

      final events = <MfeChunkInstallProgress>[];
      final sub = installer.progressOf('shop').listen(events.add);
      addTearDown(sub.cancel);

      await installer.installChunk('shop');
      expect(installer.statusOf('shop'), MfeChunkStatus.installed);

      await installer.uninstallChunk('shop');
      expect(uninstalled, <String>['shop_comp']);
      expect(installer.statusOf('shop'), MfeChunkStatus.notInstalled);

      expect(events.map((e) => e.status).toList(), const <MfeChunkStatus>[
        MfeChunkStatus.installing,
        MfeChunkStatus.installed,
        MfeChunkStatus.notInstalled,
      ]);
    });

    test('throws StateError on any use after dispose', () async {
      final installer = AndroidDeferredComponentInstaller(
        installComponent: (_) async {},
        uninstallComponent: (_) async {},
      );

      var done = false;
      final sub = installer.progressOf('shop').listen(
        (_) {},
        onDone: () => done = true,
      );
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

  group('wrapWithChunkInstaller + MfeLoader', () {
    test(
      'retries transient installChunk failure with backoff and skips loadLibrary until install succeeds',
      () {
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

          final progressStatuses = <MfeChunkStatus>[];
          final sub = installer.progressOf('shop').listen(
            (event) => progressStatuses.add(event.status),
          );

          final MfeLibraryLoader wrappedLoad = wrapWithChunkInstaller(
            mfeId: 'shop',
            installer: installer,
            loadLibrary: () async {
              loadLibraryCalls++;
            },
          );

          final clock = FakeMfeClock(DateTime.utc(2026));
          final loader = MfeLoader(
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
          expect(installer.statusOf('shop'), MfeChunkStatus.failed);
          expect(loader.stateOf('shop').value, isA<MfeLoadFailed>());
          expect(loader.autoRetryPending('shop'), isTrue);

          async.elapse(const Duration(milliseconds: 999));
          expect(installCalls, 1);
          expect(loadLibraryCalls, 0);

          async.elapse(const Duration(milliseconds: 1));
          expect(installCalls, 2);
          expect(loadLibraryCalls, 1);
          expect(completed, isTrue);
          expect(installer.statusOf('shop'), MfeChunkStatus.installed);
          expect(loader.stateOf('shop').value, isA<MfeLoaded>());
          expect(progressStatuses, const <MfeChunkStatus>[
            MfeChunkStatus.installing,
            MfeChunkStatus.failed,
            MfeChunkStatus.installing,
            MfeChunkStatus.installed,
          ]);

          sub.cancel();
          loader.dispose();
          installer.dispose();
        });
      },
    );
  });
}
