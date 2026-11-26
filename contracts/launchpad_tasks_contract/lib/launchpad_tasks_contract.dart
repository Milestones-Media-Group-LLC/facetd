@MicroContract('launchpad_tasks', version: '0.1.0')
library launchpad_tasks_contract;

import 'package:mfe_annotations/mfe_annotations.dart';

const launchpadTasksContractVersion = '0.1.0';

abstract final class LaunchpadRoutes {
  static const String tasks = '/tasks';
}

sealed class LaunchpadAddress implements MicroNodeAddress {
  const LaunchpadAddress();
}

final class LaunchpadTasksAddress extends LaunchpadAddress {
  static const String nodeId = 'launchpad.tasks';
  const LaunchpadTasksAddress();
}

sealed class TaskIntent implements MicroIntent {
  const TaskIntent();
}

final class AddTaskIntent extends TaskIntent {
  final String title;
  const AddTaskIntent(this.title);
}

sealed class TaskResult implements MicroResult {
  const TaskResult();
}

final class TaskAddedResult extends TaskResult {
  final int count;
  const TaskAddedResult(this.count);
}

/// Immutable projection of the task list after a successful command.
final class TaskAdded implements MicroEvent {
  final List<String> tasks;
  TaskAdded(List<String> tasks) : tasks = List<String>.unmodifiable(tasks);
}
