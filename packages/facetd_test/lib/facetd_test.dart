/// Testing harness for Facetd microfrontends.
///
/// Eliminates common Flutter test pitfalls: fake-async deferred `loadLibrary()`
/// hangs ([warmUpAndTest]), real isolate deadlocks ([InlineIsolateManager]),
/// perpetual spinner `pumpAndSettle` hangs ([settleFacetd]), and production
/// test-fake leakage ([FakeFacetdClock]).
library;

export 'package:facetd_runtime/facetd_runtime.dart' show FakeFacetdClock;

export 'src/inline_isolate_manager.dart';
export 'src/mock_micro_contract_bus.dart';
export 'src/test_micro_scope.dart';
export 'src/widget_test_helpers.dart';
