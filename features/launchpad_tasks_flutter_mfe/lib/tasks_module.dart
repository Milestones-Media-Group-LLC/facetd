import 'package:flutter/widgets.dart';
import 'package:launchpad_tasks_feature/launchpad_tasks_feature.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:mfe_ui_flutter/mfe_ui_flutter.dart';

part 'tasks_module.mfe.g.dart';

@MicroFrontendTarget(LaunchpadTasksFeature)
class LaunchpadTasksModule {
  const LaunchpadTasksModule();
}
