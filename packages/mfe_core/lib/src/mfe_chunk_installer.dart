import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/services.dart' show DeferredComponent;

import 'micro_federation_registry.dart' show MfeLibraryLoader;

/// Installation lifecycle state of an on-demand MFE chunk.
enum MfeChunkStatus { notInstalled, installing, installed, failed }

/// Snapshot of a chunk install or uninstall transition for a single MFE.
@immutable
final class MfeChunkInstallProgress {
  /// Identifier of the MFE whose chunk status changed.
  final String mfeId;

  /// Current installation status of the chunk.
  final MfeChunkStatus status;

  /// Number of bytes downloaded so far, when reported by the platform.
  final int bytesDownloaded;

  /// Total chunk size in bytes, when known.
  final int totalBytes;

  /// Failure object when [status] is [MfeChunkStatus.failed].
  final Object? error;

  const MfeChunkInstallProgress({
    required this.mfeId,
    required this.status,
    this.bytesDownloaded = 0,
    this.totalBytes = 0,
    this.error,
  });

  /// Download completion ratio in `[0.0, 1.0]`, or `null` when [totalBytes]
  /// is not positive.
  double? get fraction => totalBytes > 0 ? bytesDownloaded / totalBytes : null;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MfeChunkInstallProgress &&
            other.mfeId == mfeId &&
            other.status == status &&
            other.bytesDownloaded == bytesDownloaded &&
            other.totalBytes == totalBytes &&
            other.error == error;
  }

  @override
  int get hashCode =>
      Object.hash(mfeId, status, bytesDownloaded, totalBytes, error);

  @override
  String toString() =>
      'MfeChunkInstallProgress('
      'mfeId: $mfeId, '
      'status: $status, '
      'bytesDownloaded: $bytesDownloaded, '
      'totalBytes: $totalBytes, '
      'error: $error)';
}

/// Platform seam for downloading and removing deferred MFE chunks before
/// Dart's `loadLibrary()` runs.
abstract interface class MfeChunkInstaller {
  /// Ensures the chunk backing [mfeId] is installed on disk.
  Future<void> installChunk(String mfeId);

  /// Requests removal of the chunk backing [mfeId].
  Future<void> uninstallChunk(String mfeId);

  /// Broadcast stream of progress updates for [mfeId].
  Stream<MfeChunkInstallProgress> progressOf(String mfeId);

  /// Current installation status of [mfeId].
  MfeChunkStatus statusOf(String mfeId);

  /// Releases stream resources and prevents further operations.
  void dispose();
}

mixin _ChunkInstallerSupport implements MfeChunkInstaller {
  final Map<String, MfeChunkStatus> _statuses = <String, MfeChunkStatus>{};
  final Map<String, StreamController<MfeChunkInstallProgress>> _controllers =
      <String, StreamController<MfeChunkInstallProgress>>{};
  bool _disposed = false;

  bool get _isDisposed => _disposed;

  void _ensureNotDisposed() {
    if (_disposed) {
      throw StateError('$runtimeType has been disposed.');
    }
  }

  StateError _disposedError() => StateError('$runtimeType has been disposed.');

  @override
  MfeChunkStatus statusOf(String mfeId) {
    _ensureNotDisposed();
    return _statuses[mfeId] ?? MfeChunkStatus.notInstalled;
  }

  @override
  Stream<MfeChunkInstallProgress> progressOf(String mfeId) {
    _ensureNotDisposed();
    return _controllers
        .putIfAbsent(
          mfeId,
          () => StreamController<MfeChunkInstallProgress>.broadcast(sync: true),
        )
        .stream;
  }

  void _setStatusAndEmit(
    String mfeId,
    MfeChunkStatus status, {
    Object? error,
  }) {
    if (_disposed) return;
    _statuses[mfeId] = status;
    final controller = _controllers[mfeId];
    if (controller != null && !controller.isClosed) {
      controller.add(
        MfeChunkInstallProgress(mfeId: mfeId, status: status, error: error),
      );
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final controller in _controllers.values) {
      if (!controller.isClosed) {
        unawaited(controller.close());
      }
    }
    _controllers.clear();
    _statuses.clear();
  }
}

/// No-op [MfeChunkInstaller] for platforms or hosts where deferred libraries
/// are bundled directly with the application.
final class NoOpChunkInstaller
    with _ChunkInstallerSupport
    implements MfeChunkInstaller {
  NoOpChunkInstaller();

  @override
  Future<void> installChunk(String mfeId) {
    if (_isDisposed) return Future<void>.error(_disposedError());
    if (_statuses[mfeId] == MfeChunkStatus.installed) {
      return Future<void>.value();
    }
    _setStatusAndEmit(mfeId, MfeChunkStatus.installed);
    return Future<void>.value();
  }

  @override
  Future<void> uninstallChunk(String mfeId) {
    if (_isDisposed) return Future<void>.error(_disposedError());
    _setStatusAndEmit(mfeId, MfeChunkStatus.notInstalled);
    return Future<void>.value();
  }
}

/// Android Play Feature Delivery [MfeChunkInstaller] backed by
/// [DeferredComponent].
final class AndroidDeferredComponentInstaller
    with _ChunkInstallerSupport
    implements MfeChunkInstaller {
  /// Creates an installer that maps MFE ids via [componentNames] (falling back
  /// to the raw `mfeId`) before invoking [DeferredComponent].
  AndroidDeferredComponentInstaller({
    Map<String, String> componentNames = const <String, String>{},
    Future<void> Function(String componentName)? installComponent,
    Future<void> Function(String componentName)? uninstallComponent,
  }) : _componentNames = Map<String, String>.unmodifiable(componentNames),
       _installComponent = installComponent ?? _defaultInstallComponent,
       _uninstallComponent = uninstallComponent ?? _defaultUninstallComponent;

  static Future<void> _defaultInstallComponent(String componentName) =>
      DeferredComponent.installDeferredComponent(componentName: componentName);

  static Future<void> _defaultUninstallComponent(String componentName) =>
      DeferredComponent.uninstallDeferredComponent(
        componentName: componentName,
      );

  final Map<String, String> _componentNames;
  final Future<void> Function(String componentName) _installComponent;
  final Future<void> Function(String componentName) _uninstallComponent;
  final Map<String, Future<void>> _inflightInstalls = <String, Future<void>>{};

  String _componentNameFor(String mfeId) => _componentNames[mfeId] ?? mfeId;

  @override
  Future<void> installChunk(String mfeId) {
    if (_isDisposed) return Future<void>.error(_disposedError());
    if (_statuses[mfeId] == MfeChunkStatus.installed) {
      return Future<void>.value();
    }
    final inflight = _inflightInstalls[mfeId];
    if (inflight != null) return inflight;

    final future = _performInstall(mfeId);
    _inflightInstalls[mfeId] = future;
    return future;
  }

  Future<void> _performInstall(String mfeId) async {
    _setStatusAndEmit(mfeId, MfeChunkStatus.installing);
    try {
      await _installComponent(_componentNameFor(mfeId));
      if (_isDisposed) return;
      _setStatusAndEmit(mfeId, MfeChunkStatus.installed);
    } catch (error) {
      if (!_isDisposed) {
        _setStatusAndEmit(mfeId, MfeChunkStatus.failed, error: error);
      }
      rethrow;
    } finally {
      _inflightInstalls.remove(mfeId);
    }
  }

  @override
  Future<void> uninstallChunk(String mfeId) {
    if (_isDisposed) return Future<void>.error(_disposedError());
    return _performUninstall(mfeId);
  }

  Future<void> _performUninstall(String mfeId) async {
    await _uninstallComponent(_componentNameFor(mfeId));
    if (_isDisposed) return;
    _setStatusAndEmit(mfeId, MfeChunkStatus.notInstalled);
  }

  @override
  void dispose() {
    _inflightInstalls.clear();
    super.dispose();
  }
}

/// Composes [installer] ahead of [loadLibrary] so the native deferred chunk is
/// installed before Dart attempts to load the library.
MfeLibraryLoader wrapWithChunkInstaller({
  required String mfeId,
  required MfeChunkInstaller installer,
  required MfeLibraryLoader loadLibrary,
}) {
  return () async {
    await installer.installChunk(mfeId);
    await loadLibrary();
  };
}
