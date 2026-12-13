import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';
import 'package:launchpad_tasks_jaspr_mfe/tasks_module.descriptor.g.dart';
import 'package:facetd_annotations/facetd_annotations.dart';

@MicroHost(
  host: <MicroNodeSpec>[PageNodeSpec(id: 'home', segments: <PathSegment>[])],
  mounts: <Mount>[
    Mount(
      launchpad_tasksDescriptor,
      under: 'home',
      addressId: LaunchpadTasksAddress.nodeId,
    ),
  ],
)
class LaunchpadJasprHost {
  const LaunchpadJasprHost();
}
