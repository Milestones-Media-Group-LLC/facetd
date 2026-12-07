/// Jaspr SSR/hydration adapters over [mfe_runtime] and the shared navigation graph.
library;

export 'package:mfe_runtime/mfe_runtime.dart'
    show
        CapabilityRevocationStrategy,
        PreserveInPlace,
        RuntimeCapabilityGrantController,
        TruncateToAllowed,
        TruncateWithDenialPage;

export 'src/jaspr_chunk_loader.dart';
export 'src/jaspr_federation_registry.dart';
export 'src/jaspr_micro_app.dart';
export 'src/jaspr_micro_boundary.dart';
export 'src/jaspr_micro_module.dart';
export 'src/jaspr_micro_router.dart';
export 'src/jaspr_micro_scope.dart';
export 'src/jaspr_route_resolution.dart';
