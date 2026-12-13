import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/services.dart' show DeferredComponent;

import 'micro_federation_registry.dart' show FacetdLibraryLoader;

/// Installation lifecycle state of an on-demand MFE chunk.
enum FacetdChunkStatus { notInstalled, installing, installed, failed }

/// Snapshot of a chunk install or uninstall transition for a single MFE.
@immutable
final class FacetdChunkInstallProgress {
  /// Identifier of the MFE whose chunk status changed.
  final String mfeId;

  /// Current installation status of the chunk.
  final FacetdChunkStatus status;

  /// Number of bytes downloaded so far, when reported by the platform.
  final int bytesDownloaded;

  /// Total chunk size in bytes, when known.
  final int totalBytes;

  /// Failure object when [status] is [FacetdChunkStatus.failed].
  final Object? error;

  const FacetdChunkInstallProgress({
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
        other is FacetdChunkInstallProgress &&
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
      'FacetdChunkInstallProgress('
      'mfeId: $mfeId, '
      'status: $status, '
      'bytesDownloaded: $bytesDownloaded, '
      'totalBytes: $totalBytes, '
      'error: $error)';
}

/// Platform seam for downloading and removing deferred MFE chunks before
/// Dart's `loadLibrary()` runs.
abstract interface class FacetdChunkInstaller {
  /// Ensures the chunk backing [mfeId] is installed on disk.
  Future<void> installChunk(String mfeId);

  /// Requests removal of the chunk backing [mfeId].
  Future<void> uninstallChunk(String mfeId);

  /// Broadcast stream of progress updates for [mfeId].
  Stream<FacetdChunkInstallProgress> progressOf(String mfeId);

  /// Current installation status of [mfeId].
  FacetdChunkStatus statusOf(String mfeId);

  /// Releases stream resources and prevents further operations.
  void dispose();
}

mixin _ChunkInstallerSupport implements FacetdChunkInstaller {
  final Map<String, FacetdChunkStatus> _statuses =
      <String, FacetdChunkStatus>{};
  final Map<String, StreamController<FacetdChunkInstallProgress>> _controllers =
      <String, StreamController<FacetdChunkInstallProgress>>{};
  bool _disposed = false;

  bool get _isDisposed => _disposed;

  void _ensureNotDisposed() {
    if (_disposed) {
      throw StateError('$runtimeType has been disposed.');
    }
  }

  StateError _disposedError() => StateError('$runtimeType has been disposed.');

  @override
  FacetdChunkStatus statusOf(String mfeId) {
    _ensureNotDisposed();
    return _statuses[mfeId] ?? FacetdChunkStatus.notInstalled;
  }

  @override
  Stream<FacetdChunkInstallProgress> progressOf(String mfeId) {
    _ensureNotDisposed();
    return _controllers
        .putIfAbsent(
          mfeId,
          () => StreamController<FacetdChunkInstallProgress>.broadcast(
            sync: true,
          ),
        )
        .stream;
  }

  void _setStatusAndEmit(
    String mfeId,
    FacetdChunkStatus status, {
    Object? error,
  }) {
    if (_disposed) return;
    _statuses[mfeId] = status;
    final controller = _controllers[mfeId];
    if (controller != null && !controller.isClosed) {
      controller.add(
        FacetdChunkInstallProgress(mfeId: mfeId, status: status, error: error),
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

/// No-op [FacetdChunkInstaller] for platforms or hosts where deferred libraries
/// are bundled directly with the application.
final class NoOpChunkInstaller
    with _ChunkInstallerSupport
    implements FacetdChunkInstaller {
  NoOpChunkInstaller();

  @override
  Future<void> installChunk(String mfeId) {
    if (_isDisposed) return Future<void>.error(_disposedError());
    if (_statuses[mfeId] == FacetdChunkStatus.installed) {
      return Future<void>.value();
    }
    _setStatusAndEmit(mfeId, FacetdChunkStatus.installed);
    return Future<void>.value();
  }

  @override
  Future<void> uninstallChunk(String mfeId) {
    if (_isDisposed) return Future<void>.error(_disposedError());
    _setStatusAndEmit(mfeId, FacetdChunkStatus.notInstalled);
    return Future<void>.value();
  }
}

/// Android Play Feature Delivery [FacetdChunkInstaller] backed by
/// [DeferredComponent].
final class AndroidDeferredComponentInstaller
    with _ChunkInstallerSupport
    implements FacetdChunkInstaller {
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
    if (_statuses[mfeId] == FacetdChunkStatus.installed) {
      return Future<void>.value();
    }
    final inflight = _inflightInstalls[mfeId];
    if (inflight != null) return inflight;

    final future = _performInstall(mfeId);
    _inflightInstalls[mfeId] = future;
    return future;
  }

  Future<void> _performInstall(String mfeId) async {
    _setStatusAndEmit(mfeId, FacetdChunkStatus.installing);
    try {
      await _installComponent(_componentNameFor(mfeId));
      if (_isDisposed) return;
      _setStatusAndEmit(mfeId, FacetdChunkStatus.installed);
    } catch (error) {
      if (!_isDisposed) {
        _setStatusAndEmit(mfeId, FacetdChunkStatus.failed, error: error);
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
    _setStatusAndEmit(mfeId, FacetdChunkStatus.notInstalled);
  }

  @override
  void dispose() {
    _inflightInstalls.clear();
    super.dispose();
  }
}

/// Composes [installer] ahead of [loadLibrary] so the native deferred chunk is
/// installed before Dart attempts to load the library.
FacetdLibraryLoader wrapWithChunkInstaller({
  required String mfeId,
  required FacetdChunkInstaller installer,
  required FacetdLibraryLoader loadLibrary,
}) {
  return () async {
    await installer.installChunk(mfeId);
    await loadLibrary();
  };
}
