// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// MicroDescriptorGenerator
// **************************************************************************

// Eager graph spec for `launchpad_tasks`. Import this library instead of the deferred module.
// ignore_for_file: depend_on_referenced_packages
import 'package:facetd_core/facetd_core.dart';
import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';

const FacetdGraphDescriptor launchpad_tasksDescriptor = FacetdGraphDescriptor(
  mfeId: 'launchpad_tasks',
  moduleUri: 'package:launchpad_tasks_flutter_mfe/tasks_module.dart',
  requires: {'launchpad_tasks': '^0.1.0'},
  intents: {AddTaskIntent},
  nodes: [
    PageNodeSpec(
      id: 'tasks',
      segments: [LiteralSegment('tasks')],
      transition: MicroTransition.native,
    ),
  ],
);
