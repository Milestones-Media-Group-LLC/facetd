import 'package:launchpad_tasks_feature/launchpad_tasks_feature.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:facetd/facetd.dart';
import 'package:facetd_ui_jaspr/facetd_ui_jaspr.dart';

part 'tasks_module.jaspr.g.dart';

@MicroFrontendTarget(LaunchpadTasksFeature)
class LaunchpadTasksModule {
  const LaunchpadTasksModule();
}
