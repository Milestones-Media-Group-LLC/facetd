import 'package:facetd_annotations/facetd_annotations.dart';

import 'launchpad_tasks_contract.dart';

/// Explicit composition for the first starter slice. This pure descriptor
/// can be consumed by either renderer; the generated variant follows codegen.
const launchpadTasksGraph = FacetdGraphDescriptor(
  mfeId: 'launchpad_tasks',
  moduleUri: 'package:launchpad_tasks_flutter_mfe/tasks_module.dart',
  requires: {'launchpad_tasks': '^0.1.0'},
  intents: {AddTaskIntent},
  nodes: [
    PageNodeSpec(id: 'launchpad.tasks', segments: [LiteralSegment('tasks')]),
  ],
);
