import 'dart:convert';
import 'dart:io';

import 'contract_surface.dart';
import 'graph_descriptor_surface.dart';
import 'workspace_scanner.dart';

/// Descriptor surface paired with its workspace-relative source path.
class WorkspaceDescriptorEntry {
  final String path;
  final GraphDescriptorSurface surface;

  const WorkspaceDescriptorEntry({required this.path, required this.surface});

  Map<String, Object?> toJson() => surface.toJson(path: path);
}

/// Unified static AST introspection schema over a Facetd workspace, combining
/// [ContractSurface]s, [GraphDescriptorSurface]s, and a pure-Dart Mermaid
/// topology diagram (`toMermaid`).
class FacetdWorkspaceIntrospection {
  static const String schemaVersion = '1.0.0';

  /// Absolute path of the scanned workspace root.
  final String rootPath;

  /// Contract package directory name -> extracted [ContractSurface].
  final Map<String, ContractSurface> contracts;

  /// Every `*.descriptor.g.dart` found in the workspace, sorted by path.
  final List<WorkspaceDescriptorEntry> descriptors;

  /// Mermaid `flowchart TD` diagram of all discovered graph descriptors.
  final String mermaid;

  const FacetdWorkspaceIntrospection({
    required this.rootPath,
    required this.contracts,
    required this.descriptors,
    required this.mermaid,
  });

  /// Scans [root] and builds a unified [FacetdWorkspaceIntrospection] snapshot.
  static FacetdWorkspaceIntrospection scan(
    Directory root, {
    List<String> roots = FacetdWorkspaceScanner.defaultRoots,
  }) {
    final absoluteRoot = root.absolute;
    final rootPrefix = absoluteRoot.path.endsWith(Platform.pathSeparator)
        ? absoluteRoot.path
        : '${absoluteRoot.path}${Platform.pathSeparator}';

    final contracts = <String, ContractSurface>{};
    if (roots.contains('contracts')) {
      final contractsDir = Directory(
        '${absoluteRoot.path}${Platform.pathSeparator}contracts',
      );
      if (contractsDir.existsSync()) {
        final packages = contractsDir.listSync().whereType<Directory>().toList()
          ..sort((a, b) => a.path.compareTo(b.path));
        for (final pkg in packages) {
          final name = _baseName(pkg.path);
          contracts[name] = ContractSurface.extract(pkg);
        }
      }
    }

    final descriptors = <WorkspaceDescriptorEntry>[];
    for (final rootName in roots) {
      final dir = Directory(
        '${absoluteRoot.path}${Platform.pathSeparator}$rootName',
      );
      if (!dir.existsSync()) continue;
      for (final file in _descriptorFiles(dir)) {
        final rel = file.path.startsWith(rootPrefix)
            ? file.path.substring(rootPrefix.length).replaceAll('\\', '/')
            : file.path.replaceAll('\\', '/');
        final surface = GraphDescriptorSurface.fromSources([
          file.readAsStringSync(),
        ]);
        descriptors.add(WorkspaceDescriptorEntry(path: rel, surface: surface));
      }
    }
    descriptors.sort((a, b) => a.path.compareTo(b.path));

    final mermaid = toMermaid([for (final entry in descriptors) entry.surface]);

    return FacetdWorkspaceIntrospection(
      rootPath: absoluteRoot.path,
      contracts: contracts,
      descriptors: descriptors,
      mermaid: mermaid,
    );
  }

  /// Renders a Mermaid `flowchart TD` diagram from parsed
  /// [GraphDescriptorSurface]s, matching `facetd_core`'s `toMermaid` output.
  static String toMermaid(Iterable<GraphDescriptorSurface> descriptors) {
    final buffer = StringBuffer('flowchart TD\n');
    final seen = <String>{};

    for (final descriptor in descriptors) {
      for (final node in descriptor.nodes) {
        final rawId = node.id;
        if (rawId == null || rawId.isEmpty) continue;
        final id = _safe(rawId);
        if (!seen.add(id)) continue;
        buffer.writeln('  $id["${_label(node)}"]');
      }
    }

    for (final descriptor in descriptors) {
      for (final node in descriptor.nodes) {
        final rawId = node.id;
        if (rawId == null || rawId.isEmpty) continue;
        final id = _safe(rawId);
        final parent = node.parent;
        if (parent != null && parent.isNotEmpty) {
          buffer.writeln('  ${_safe(parent)} --> $id');
        }
        if (node.kind == 'mount' &&
            node.addressId != null &&
            node.addressId!.isNotEmpty) {
          buffer.writeln('  $id -.-> ${_safe(node.addressId!)}');
        }
        if (node.kind == 'redirect' &&
            node.toNodeId != null &&
            node.toNodeId!.isNotEmpty) {
          buffer.writeln('  $id --> ${_safe(node.toNodeId!)}');
        }
      }
    }

    return buffer.toString();
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'rootPath': rootPath,
    'contracts': {
      for (final entry in contracts.entries)
        entry.key: {
          ...entry.value.toJson(),
          if (entry.value.problems.isNotEmpty) 'problems': entry.value.problems,
        },
    },
    'descriptors': [for (final entry in descriptors) entry.toJson()],
    'mermaid': mermaid,
  };

  String renderJson({bool pretty = true}) => pretty
      ? '${const JsonEncoder.withIndent('  ').convert(toJson())}\n'
      : '${jsonEncode(toJson())}\n';

  static String _safe(String raw) => raw.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');

  static String _label(GraphNodeSurface node) => switch (node.kind) {
    'page' => '${node.id} (page)',
    'group' => '${node.id} (group)',
    'mount' => '${node.id} → ${node.addressId}',
    'redirect' => '${node.id} ⤳ ${node.toNodeId}',
    'shell' => '${node.id} (shell)',
    _ => '${node.id} (${node.kind})',
  };

  static Iterable<File> _descriptorFiles(Directory dir) sync* {
    final entries = dir.listSync(followLinks: false)
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final entity in entries) {
      if (entity is Directory) {
        if (FacetdWorkspaceScanner.skippedDirectoryNames.contains(
          _baseName(entity.path),
        )) {
          continue;
        }
        yield* _descriptorFiles(entity);
      } else if (entity is File &&
          GraphDescriptorSurface.isDescriptorPath(entity.path)) {
        yield entity;
      }
    }
  }

  static String _baseName(String path) {
    final normalized = path.replaceAll('\\', '/');
    final slash = normalized.lastIndexOf('/');
    return slash == -1 ? normalized : normalized.substring(slash + 1);
  }
}
