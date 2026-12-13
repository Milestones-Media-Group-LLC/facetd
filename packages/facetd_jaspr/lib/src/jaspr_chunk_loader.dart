import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';

import 'jaspr_micro_module.dart';

/// Deferred hydration chunk loader.
///
/// Route activation goes through [load] so a denied or guard-rejected match
/// can be observed as "no chunk fetched". [log] records MFE ids in call order.
/// The underlying [RuntimeFacetdLoader] still single-flights, backs off, and
/// refuses to retry incompatible contracts.
final class JasprHydrationChunkLoader {
  JasprHydrationChunkLoader({required this.loader, List<String>? log})
    : log = log ?? <String>[];

  final RuntimeFacetdLoader<JasprMicroModule> loader;

  /// MFE ids whose deferred library was requested. Never written for a
  /// capability denial.
  final List<String> log;

  Future<void> load(
    String mfeId, {
    FacetdLoadPolicy policy = FacetdLoadPolicy.onDemand,
  }) {
    log.add(mfeId);
    return loader.load(mfeId, policy: policy);
  }
}
