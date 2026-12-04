import 'package:launchpad_tasks_feature/launchpad_tasks_feature.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_jaspr/mfe_jaspr.dart';
import 'package:mfe_runtime/mfe_runtime.dart';
import 'package:mfe_ui_jaspr/mfe_ui_jaspr.dart';

part 'tasks_module.jaspr.g.dart';

@MicroFrontendTarget(LaunchpadTasksFeature)
class LaunchpadTasksModule {
  const LaunchpadTasksModule();
}
