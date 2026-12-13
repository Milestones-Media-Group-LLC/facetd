import 'dart:async';

import 'package:facetd_tokens_jaspr/facetd_tokens_jaspr.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:launchpad_tasks_contract/launchpad_tasks_contract.dart';
import 'package:launchpad_tasks_feature/launchpad_tasks_feature.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:facetd/facetd.dart';
import 'package:facetd_ui_jaspr/facetd_ui_jaspr.dart';

import 'app.jaspr_host.g.dart';

/// Prewarms deferred Jaspr MFE libraries for synchronous unit/component tests.
Future<void> warmUpLaunchpadJaspr() => warmUpJasprFederatedLibraries();

/// Isolated per-session container holding one contract bus, root scope,
/// task counter, and composed Jaspr host app.
final class LaunchpadJasprSession {
  LaunchpadJasprSession() {
    rootScope = DefaultMicroScope(bus: bus);
    taskCount = LaunchpadTaskCounter.attachToScope(rootScope);
    _hostMicroApp = $LaunchpadJasprHostJasprMicroApp(
      bus: bus,
      rootScope: rootScope,
      homeBuilder: (context, params) => FacetdJasprViewHost<int>(
        params: params,
        controllerFactory: LaunchpadHomeController.new,
      ),
      providedContracts: <String, String>{
        'launchpad_tasks': launchpadTasksContractVersion,
      },
    );
  }

  final bus = MicroContractBus();
  late final MicroScope rootScope;
  late final LaunchpadTaskCounter taskCount;
  late final $LaunchpadJasprHostJasprMicroApp _hostMicroApp;

  JasprMicroApp get app => _hostMicroApp.app;

  Future<void> dispose() async {
    await app.registry.dispose();
    bus.dispose();
  }
}

/// Root Jaspr component for Launchpad, matching [LaunchpadApp] behaviorally and
/// visually via [FacetdJasprThemeProvider], [facetdUiStyleElement], and
/// [JasprMicroRouter].
class LaunchpadJasprApp extends StatefulComponent {
  final LaunchpadJasprSession? session;
  final String? initialRoute;
  final bool dark;

  const LaunchpadJasprApp({
    super.key,
    this.session,
    this.initialRoute,
    this.dark = false,
  });

  @override
  State<LaunchpadJasprApp> createState() => _LaunchpadJasprAppState();
}

class _LaunchpadJasprAppState extends State<LaunchpadJasprApp> {
  late final LaunchpadJasprSession _session =
      component.session ?? LaunchpadJasprSession();

  @override
  void dispose() {
    if (component.session == null) {
      unawaited(_session.dispose());
    }
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    return FacetdJasprThemeProvider(
      tokens: FacetdCssDesignTokens.baseline(),
      darkTokens: FacetdCssDesignTokens.dark(),
      dark: component.dark,
      child: div(
        <Component>[
          facetdUiStyleElement(),
          JasprMicroRouter(
            app: _session.app,
            initialLocation: component.initialRoute,
          ),
        ],
        attributes: component.dark
            ? const <String, String>{'data-facetd-theme': 'dark'}
            : null,
      ),
    );
  }
}
