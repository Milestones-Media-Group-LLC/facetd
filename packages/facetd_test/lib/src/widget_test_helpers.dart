import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_micro_scope.dart';

/// Ticker-safe settling helper that advances [frames] frames of [step] each.
///
/// Unlike `WidgetTester.pumpAndSettle`, this never hangs on pages that contain
/// repeating progress indicators or continuous animations.
Future<void> settleFacetd(
  WidgetTester tester, {
  int frames = 8,
  Duration step = const Duration(milliseconds: 100),
}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(step);
  }
}

/// Registers [warmUp] via `setUpAll` once per group so deferred `loadLibrary()`
/// calls complete outside Flutter's fake-async zone, then defines [body].
///
/// Use this around host/federation widget test groups instead of manually
/// calling `setUpAll(warmUpFederatedLibraries)` in every test file.
void warmUpAndTest(
  String description,
  Future<void> Function() warmUp,
  void Function() body,
) {
  group(description, () {
    setUpAll(warmUp);
    body();
  });
}

/// Pumps a [MicroRouterConfig]-backed `MaterialApp.router` for [registry] and
/// settles safely without hanging on perpetual animations.
///
/// Automatically disposes the created [MicroRouterConfig] via `addTearDown`.
Future<MicroRouterConfig> pumpMicroApp(
  WidgetTester tester, {
  required MicroFederationRegistry registry,
  String? initialRoute,
  String initialLocation = '/',
  ThemeData? theme,
  ThemeData? darkTheme,
  ThemeMode? themeMode,
  Locale? locale,
  List<LocalizationsDelegate<dynamic>> localizationsDelegates = const [],
  MicroHostPageBuilder? hostPageBuilder,
  MicroCapabilityDeniedBuilder? capabilityDeniedBuilder,
  int settleFrames = 8,
}) async {
  final config = MicroRouterConfig(
    registry: registry,
    initialLocation: initialLocation,
    initialRoute: initialRoute,
    hostPageBuilder: hostPageBuilder,
    capabilityDeniedBuilder: capabilityDeniedBuilder,
  );
  addTearDown(config.dispose);

  await tester.pumpWidget(
    MaterialApp.router(
      theme: theme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: [
        FacetdLocalizations.delegate,
        ...localizationsDelegates,
      ],
      routerConfig: config,
    ),
  );
  await settleFacetd(tester, frames: settleFrames);
  return config;
}

/// Pumps a single MFE [child] widget inside a [MaterialApp] and [MicroBoundary]
/// backed by [scope] (creating a [TestMicroScope] automatically when omitted).
Future<MicroScope> pumpFacetdRoute(
  WidgetTester tester, {
  required Widget child,
  MicroScope? scope,
  ThemeData? theme,
  Locale? locale,
  @Deprecated('Use errorBuilder instead.') WidgetBuilder? fallbackBuilder,
  MicroBoundaryErrorBuilder? errorBuilder,
  int maxRetries = 3,
  bool resetScopeOnRetry = false,
  VoidCallback? onDismiss,
  String? mfeId,
  String? routeName,
  int settleFrames = 4,
}) async {
  final effectiveScope = scope ?? TestMicroScope();
  if (scope == null) {
    addTearDown(effectiveScope.dispose);
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      locale: locale,
      localizationsDelegates: const [FacetdLocalizations.delegate],
      home: MicroBoundary(
        scope: effectiveScope,
        fallbackBuilder: fallbackBuilder,
        errorBuilder: errorBuilder,
        maxRetries: maxRetries,
        resetScopeOnRetry: resetScopeOnRetry,
        onDismiss: onDismiss,
        mfeId: mfeId,
        routeName: routeName,
        child: child,
      ),
    ),
  );
  await settleFacetd(tester, frames: settleFrames);
  return effectiveScope;
}

/// Asserts that [MicroBoundary] isolated a fault without leaking an uncaught
/// exception to [tester] and rendered the default (or [expectedMessage])
/// fallback UI.
void expectFaultIsolated(
  WidgetTester tester, {
  String? expectedMessage,
}) {
  expect(
    tester.takeException(),
    isNull,
    reason: 'MicroBoundary should trap subtree faults without leaking to FlutterError.',
  );
  if (expectedMessage != null) {
    expect(find.textContaining(expectedMessage), findsWidgets);
  } else {
    expect(
      find.text(const FacetdLocalizations().faultTitle),
      findsOneWidget,
    );
  }
}
