import 'package:flutter/widgets.dart';
import 'package:launchpad_tasks_feature/launchpad_tasks_feature.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_ui_flutter/facetd_ui_flutter.dart';

part 'tasks_module.mfe.g.dart';

@MicroFrontendTarget(LaunchpadTasksFeature)
class LaunchpadTasksModule {
  const LaunchpadTasksModule();
}
