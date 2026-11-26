// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// MicroDescriptorGenerator
// **************************************************************************

// Eager graph spec for `launchpad_tasks`. Import this library instead of the deferred module.
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';

const MfeGraphDescriptor launchpad_tasksDescriptor = MfeGraphDescriptor(
  mfeId: 'launchpad_tasks',
  moduleUri: 'package:launchpad_tasks_flutter_mfe/tasks_module.dart',
  requires: {'launchpad_tasks': '^0.1.0'},
  intents: {AddTaskIntent},
  nodes: [
    PageNodeSpec(
      id: 'launchpad.tasks',
      segments: [LiteralSegment('tasks')],
      transition: MicroTransition.native,
    ),
  ],
);
