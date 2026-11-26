import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';
import 'package:launchpad_tasks_flutter_mfe/tasks_module.descriptor.g.dart';
import 'package:mfe_annotations/mfe_annotations.dart';

/// Host composition source. The generator verifies the graph before emitting
/// the deferred imports, contract checks and registry wiring.
@MicroHost(
  host: [PageNodeSpec(id: 'home', segments: [])],
  mounts: [
    Mount(
      launchpad_tasksDescriptor,
      under: 'home',
      addressId: LaunchpadTasksAddress.nodeId,
    ),
  ],
)
final class LaunchpadHost {}
