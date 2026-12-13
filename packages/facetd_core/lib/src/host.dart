/// Host decision record (M17.4).
///
/// Lives in its own library so [FacetdGraphDescriptor] can stay in `graph.dart`
/// without a cycle through [MicroTransition].
library;

import 'package:meta/meta_meta.dart';

import 'graph.dart';

/// One mount edge in a [@MicroHost] decision record.
///
/// [descriptor] must be a top-level const. [under] is a node id in the host
/// descriptor (use a [GroupNodeSpec] to mount at a path that should not be a
/// page). [addressId] is a contract `static const String nodeId`.
class Mount {
  final FacetdGraphDescriptor descriptor;

  /// Host node this mount is a child of.
  final String under;

  /// Contract-exported address id.
  final String addressId;

  /// When more than one mount uses [addressId], locate() prefers this one.
  final bool canonical;

  /// Capabilities granted by crossing this edge. Not a self-grant: they are
  /// read from the host composition, never from the mounted MFE's scope.
  final Set<String> grants;

  /// Capabilities masked (stripped from the effective grant set) when crossing
  /// this mount edge.
  final Set<String> maskCaps;

  /// Capabilities explicitly denied when crossing this mount edge.
  final Set<String> deniedCaps;

  const Mount(
    this.descriptor, {
    required this.under,
    required this.addressId,
    this.canonical = false,
    this.grants = const {},
    this.maskCaps = const {},
    this.deniedCaps = const {},
  });
}

/// Decision record for a generated host composition.
///
/// The annotated class lives in its own library (`app.dart` →
/// `app.host.g.dart`). `main.dart` imports the generated library so the
/// generator never sees an input that imports its own output.
@Target({TargetKind.classType})
class MicroHost {
  /// Host-owned nodes. Mount edges come from [mounts], not from this list.
  final List<MicroNodeSpec> host;

  final List<Mount> mounts;

  /// Capabilities granted at the root of the composition.
  final Set<String> grants;

  const MicroHost({
    this.host = const [],
    this.mounts = const [],
    this.grants = const {},
  });
}
