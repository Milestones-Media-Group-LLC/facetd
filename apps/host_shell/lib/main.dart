import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_concurrency/mfe_concurrency.dart';
import 'package:design_tokens/tokens/default.tokens.g.dart';
import 'package:catalog_contract/catalog_contract.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:receipt_mfe/receipt_module.dart';
import 'package:catalog_mfe/catalog_module.dart' deferred as catalog_mfe;
import 'package:checkout_mfe/checkout_module.dart' deferred as checkout_mfe;

void main() {
  // Web: `/catalog/product/p-watch` instead of `/#/catalog/...`, so MFE
  // routes are real, shareable URLs (the server must fall back to
  // index.html). No-op on other platforms.
  usePathUrlStrategy();

  FlutterError.onError = (FlutterErrorDetails details) {
    debugPrint('=== FLUTTER_EXCEPTION ===: ${details.exceptionAsString()}');
    debugPrint(details.stack.toString());
  };

  final bus = MicroContractBus();
  final registry = buildHostRegistry(bus);
  final receiptService = startReceiptService(registry);
  unawaited(receiptService.onInitialize());

  runApp(ShowcaseHostApp(registry: registry));
}

/// Builds the host's [MicroFederationRegistry]: every UI MFE is described by
/// an [MfeManifest] whose code stays behind `deferred as` until the first
/// matching route (or owned intent) is hit. Also installs bus tracing and
/// fault reporting; the [InMemoryTelemetrySink] and [InMemoryFaultReporter]
/// are available from `registry.rootScope`.
MicroFederationRegistry buildHostRegistry(
  MicroContractBus bus, {
  List<MicroRouteGuard> catalogGuards = const [],
  List<MicroRouteGuard> checkoutGuards = const [],
}) {
  final registry = MicroFederationRegistry(
    bus: bus,
    providedContracts: {
      'checkout': checkoutContractVersion,
      'catalog': catalogContractVersion,
    },
  );

  // Observability: every dispatch becomes a trace span (in-memory for the
  // dashboard, Timeline/postEvent for DevTools) and every MicroBoundary fault
  // is reported to the root-scope reporter that all route scopes inherit.
  final traceSink = InMemoryTelemetrySink();
  final faultReporter = InMemoryFaultReporter();
  registry.rootScope
    ..registerSingleton<InMemoryTelemetrySink>(traceSink)
    ..registerSingleton<InMemoryFaultReporter>(faultReporter)
    ..registerSingleton<MicroFaultReporter>(faultReporter);
  bus.addInterceptor(
    MicroTraceInterceptor(
      sinks: [traceSink, const DeveloperTimelineSink()],
      ownerOf: registry.ownerOfIntent,
    ),
  );

  registry.registerManifest(
    MfeManifest(
      id: 'catalog',
      routePrefixes: const [CatalogRoutes.catalog],
      loadLibrary: catalog_mfe.loadLibrary,
      builder: (scope) => catalog_mfe.$CatalogModuleFederation(scope),
      guards: catalogGuards,
      intents: const {BrowseCatalogIntent, InspectProductIntent},
      loadedRequires: () =>
          catalog_mfe.$CatalogModuleFederation.contractRequirements,
    ),
  );

  registry.registerManifest(
    MfeManifest(
      id: 'checkout',
      routePrefixes: const [CheckoutRoutes.prefix],
      loadLibrary: checkout_mfe.loadLibrary,
      builder: (scope) => checkout_mfe.$CheckoutModuleFederation(scope),
      guards: checkoutGuards,
      intents: const {StartCheckoutIntent, OneClickBuyIntent},
      loadedRequires: () =>
          checkout_mfe.$CheckoutModuleFederation.contractRequirements,
    ),
  );

  return registry;
}

/// Eagerly downloads every deferred MFE bundle without registering anything.
///
/// Hosts that prefer prefetching over on-demand loading can call this after
/// first frame; the registry still performs `registerOnBus` lazily. Widget
/// tests should await this in `setUpAll`: under `flutter test` the VM only
/// completes a *first* `loadLibrary()` for one library per isolate inside the
/// fake-async clock, later ones need a real event-loop turn.
Future<void> warmUpFederatedLibraries() async {
  await catalog_mfe.loadLibrary();
  await checkout_mfe.loadLibrary();
}

/// Starts the headless receipt MFE in its own child scope of the registry and
/// registers it on the shared bus.
ReceiptServiceModule startReceiptService(
  MicroFederationRegistry registry, {
  IsolateManager? isolateManager,
}) {
  final service = ReceiptServiceModule(
    scope: registry.rootScope.createChildScope(),
    isolateManager: isolateManager,
  );
  service.registerOnBus(registry.bus);
  return service;
}

/// Available theme presets for demonstrating dynamic design token hot-swapping.
enum ThemePreset {
  baseline('Default Theme'),
  dark('Dark Baseline'),
  midnightGold('Midnight Luxury'),
  cyberpunk('Cyberpunk Neon'),
  emeraldForest('Emerald Minimal');

  final String label;
  const ThemePreset(this.label);

  bool get isDark => this == dark || this == midnightGold || this == cyberpunk;
}

class ShowcaseHostApp extends StatefulWidget {
  final MicroFederationRegistry registry;

  /// Worker pool used by the dashboard for zero-copy hashing and receipt
  /// re-verification; defaults to [IsolateManager.instance].
  final IsolateManager? isolateManager;

  /// Runs on `MaterialApp.router` with URL-addressable MFE routes. `false`
  /// keeps the legacy `onGenerateRoute` navigator (removed after M15).
  final bool useRouter;

  /// Deep link to open on start (router mode only); defaults to the
  /// platform's initial route.
  final String? initialRoute;

  const ShowcaseHostApp({
    super.key,
    required this.registry,
    this.isolateManager,
    this.useRouter = true,
    this.initialRoute,
  });

  MicroContractBus get bus => registry.bus;

  @override
  State<ShowcaseHostApp> createState() => _ShowcaseHostAppState();
}

/// The page stack a deep link opens with, bottom first: the dashboard, then
/// the catalog under any product, then the target itself.
List<MicroRouteConfiguration> hostStackFor(MicroRouteConfiguration target) {
  final home = MicroRouteConfiguration.parse('/');
  final catalog = MicroRouteConfiguration.parse(CatalogRoutes.catalog);
  return [
    home,
    if (target.path.startsWith('${CatalogRoutes.catalog}/product/')) catalog,
    if (target != home) target,
  ];
}

class _ShowcaseHostAppState extends State<ShowcaseHostApp> {
  final ValueNotifier<ThemePreset> _currentTheme =
      ValueNotifier<ThemePreset>(ThemePreset.baseline);
  MicroRouterConfig? _routerConfig;

  @override
  void initState() {
    super.initState();
    if (widget.useRouter) {
      _routerConfig = MicroRouterConfig(
        registry: widget.registry,
        initialRoute: widget.initialRoute,
        stackBuilder: hostStackFor,
        restorationScopeId: 'micro-router',
        hostPageBuilder: (context, location) =>
            location.path == '/' ? _buildDashboard() : null,
      );
    }
    _currentTheme.addListener(_onThemeChanged);
  }

  void _onThemeChanged() => setState(() {});

  @override
  void dispose() {
    _currentTheme.dispose();
    _routerConfig?.dispose();
    super.dispose();
  }

  /// Router pages are built once per stack entry, so the dashboard listens to
  /// the theme notifier itself instead of relying on an app rebuild.
  Widget _buildDashboard() => ValueListenableBuilder<ThemePreset>(
    valueListenable: _currentTheme,
    builder: (context, preset, _) => ShowcaseDashboard(
      registry: widget.registry,
      isolateManager: widget.isolateManager ?? IsolateManager.instance,
      currentTheme: preset,
      onThemeChanged: (preset) => _currentTheme.value = preset,
    ),
  );

  MfeDesignTokens _resolveDesignTokens(ThemePreset preset) {
    switch (preset) {
      case ThemePreset.baseline:
        return MfeDesignTokens.baseline();
      case ThemePreset.dark:
        return MfeDesignTokens.dark();
      case ThemePreset.midnightGold:
        return MfeDesignTokens.fromRemoteJson({
          'semantic.surface.primary': '#1E1E2E',
          'semantic.surface.surface': '#2D2D44',
          'semantic.surface.background': '#12121A',
          'semantic.surface.text.primary': '#FFD700',
          'semantic.surface.text.secondary': '#C0C0C0',
          'semantic.spacing.md': '18px',
          'semantic.radius.medium': '14px',
          'semantic.motion.normal': '400ms',
        });
      case ThemePreset.cyberpunk:
        return MfeDesignTokens.fromRemoteJson({
          'semantic.surface.primary': '#FF3399',
          'semantic.surface.surface': '#1B0A3A',
          'semantic.surface.background': '#0D0221',
          'semantic.surface.text.primary': '#FFFFFF',
          'semantic.surface.text.secondary': '#00F0FF',
          'semantic.spacing.md': '20px',
          'semantic.radius.medium': '4px',
          'semantic.elevation.medium': 12,
        });
      case ThemePreset.emeraldForest:
        return MfeDesignTokens.fromRemoteJson({
          'semantic.surface.primary': '#2E7D32',
          'semantic.surface.surface': '#E8F5E9',
          'semantic.surface.background': '#F1F8E9',
          'semantic.surface.text.primary': '#1B5E20',
          'semantic.surface.text.secondary': '#256B29',
          'semantic.spacing.md': '16px',
          'semantic.radius.medium': '16px',
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final preset = _currentTheme.value;
    final tokens = _resolveDesignTokens(preset);
    final theme = ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      colorScheme: ColorScheme.fromSeed(
        seedColor: tokens.resolveSurface(tokens.surfacePrimary),
        brightness: preset.isDark ? Brightness.dark : Brightness.light,
        surface: tokens.resolveSurface(tokens.surfaceSurface),
      ),
      scaffoldBackgroundColor: tokens.resolveSurface(tokens.surfaceBackground),
      extensions: [tokens],
    );

    final routerConfig = _routerConfig;
    if (routerConfig != null) {
      // Every location is resolved by the delegate: `/` is the dashboard,
      // everything else goes through the registry (contract checks, guards,
      // deferred loading, generated transition-aware pages).
      return MaterialApp.router(
        title: 'MFE Architecture Showcase',
        debugShowCheckedModeBanner: false,
        theme: theme,
        // Restores the URL (and with it the page stack: selected product,
        // cart) plus every MicroRestorableState after process death.
        restorationScopeId: 'host',
        routerConfig: routerConfig,
      );
    }

    return MaterialApp(
      title: 'MFE Architecture Showcase',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: _buildDashboard(),
      // Every federated route (deferred loading, guards, transitions) is
      // resolved by the registry; nothing is hardcoded in the host.
      onGenerateRoute: widget.registry.onGenerateRoute,
    );
  }
}

/// One-line log text for a fired [event].
String describeEvent(MicroEvent event) => switch (event) {
  PaymentAuthorized(:final transactionId) => 'PaymentAuthorized: $transactionId',
  CartUpdatedEvent(:final cartId, :final itemCount) =>
    'CartUpdated: $cartId ($itemCount item)',
  ReceiptGeneratedEvent(:final transactionId, :final sha256Digest) =>
    'ReceiptGenerated: $transactionId sha256=${sha256Digest.substring(0, 12)}…',
  _ => 'Event: ${event.runtimeType}',
};

/// One-line log text for a dispatch [span].
String describeSpan(MicroTraceSpan span) {
  final outcome = switch (span.outcome) {
    MicroSpanOutcome.completed => 'completed › ${span.resultType}',
    MicroSpanOutcome.cancelled => 'cancelled (${span.detail ?? 'no reason'})',
    MicroSpanOutcome.faulted => 'faulted: ${span.detail}',
    MicroSpanOutcome.timedOut => 'timed out',
  };
  final owner = span.ownerMfe == null ? '' : ' @${span.ownerMfe}';
  return '${span.intentType} dispatched › $outcome in '
      '${span.duration.inMilliseconds}ms$owner';
}

/// Formats a latency for the dashboard (`—` when there is no data yet).
String formatLatency(Duration? latency) => latency == null
    ? '—'
    : latency.inMilliseconds >= 1
    ? '${latency.inMilliseconds}ms'
    : '${latency.inMicroseconds}µs';

/// One telemetry log line: a kind icon plus timestamped text.
typedef _LogEntry = ({IconData icon, String text});

/// Verification status of a receipt shown in the dashboard feed.
enum ReceiptVerification { verifying, verified, mismatch, unreadable }

class _ReceiptEntry {
  final ReceiptGeneratedEvent event;
  ReceiptVerification status;
  String? recomputedDigest;
  int readCount = 0;

  _ReceiptEntry(this.event) : status = ReceiptVerification.verifying;
}

class ShowcaseDashboard extends StatefulWidget {
  final MicroFederationRegistry registry;
  final IsolateManager isolateManager;
  final ThemePreset currentTheme;
  final ValueChanged<ThemePreset> onThemeChanged;

  const ShowcaseDashboard({
    super.key,
    required this.registry,
    required this.isolateManager,
    required this.currentTheme,
    required this.onThemeChanged,
  });

  MicroContractBus get bus => registry.bus;

  @override
  State<ShowcaseDashboard> createState() => _ShowcaseDashboardState();
}

class _ShowcaseDashboardState extends State<ShowcaseDashboard>
    with SingleTickerProviderStateMixin {
  final List<_LogEntry> _telemetryLogs = [];
  final List<_ReceiptEntry> _receipts = [];
  final TextEditingController _cartIdController =
      TextEditingController(text: 'cart_premium_99');
  bool _isProcessingConcurrency = false;
  String _concurrencyResult = '';
  late final AnimationController _animController;
  StreamSubscription<MicroEvent>? _eventSubscription;
  StreamSubscription<ReceiptGeneratedEvent>? _receiptSubscription;
  InMemoryTelemetrySink? _traceSink;
  InMemoryFaultReporter? _faultReporter;
  MicroTraceSpan? _lastLoggedSpan;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    final rootScope = widget.registry.rootScope;
    _traceSink = rootScope.maybeGet<InMemoryTelemetrySink>()
      ?..addListener(_onTrace);
    _faultReporter = rootScope.maybeGet<InMemoryFaultReporter>()
      ?..addListener(_onFault);
    _eventSubscription = widget.bus.on<MicroEvent>().listen(
      (event) => _log(describeEvent(event), icon: Icons.bolt),
    );
    _receiptSubscription =
        widget.bus.on<ReceiptGeneratedEvent>().listen(_onReceiptGenerated);
  }

  @override
  void dispose() {
    _traceSink?.removeListener(_onTrace);
    _faultReporter?.removeListener(_onFault);
    _eventSubscription?.cancel();
    _receiptSubscription?.cancel();
    _animController.dispose();
    _cartIdController.dispose();
    super.dispose();
  }

  /// Logs the newest span (the sink also notifies for events, which the
  /// bus listener logs with their payload).
  void _onTrace() {
    final spans = _traceSink!.spans;
    final latest = spans.isEmpty ? null : spans.last;
    if (latest == null || identical(latest, _lastLoggedSpan)) {
      if (mounted) setState(() {});
      return;
    }
    _lastLoggedSpan = latest;
    _log(describeSpan(latest), icon: Icons.swap_horiz);
  }

  void _onFault() {
    if (mounted) setState(() {});
  }

  /// Prepends a timestamped log line; [icon] marks its kind (glyphs are
  /// drawn as icons, not text, so no web fallback font is ever fetched).
  void _log(String message, {IconData icon = Icons.chevron_right}) {
    if (!mounted) return;
    setState(() {
      _telemetryLogs.insert(
        0,
        (
          icon: icon,
          text: '[${DateTime.now().toIso8601String().substring(11, 19)}] $message',
        ),
      );
    });
  }

  /// Independently re-verifies each receipt: materializes the zero-copy
  /// envelope (twice, to prove the cached read) and recomputes the SHA-256 on a
  /// background isolate, then compares it to the digest the receipt MFE sent.
  Future<void> _onReceiptGenerated(ReceiptGeneratedEvent event) async {
    final entry = _ReceiptEntry(event);
    if (!mounted) return;
    setState(() => _receipts.insert(0, entry));

    final envelope = event.receiptEnvelope;
    if (envelope is! TransferableDataEnvelope) {
      setState(() => entry.status = ReceiptVerification.unreadable);
      return;
    }

    try {
      final bytes = envelope.materializeBytes();
      final json = envelope.materializeJson(); // second read: served from cache
      entry.readCount = json.isEmpty ? 1 : 2;
      final recomputed = await widget.isolateManager.computeSha256Checksum(bytes);
      if (!mounted) return;
      setState(() {
        entry.recomputedDigest = recomputed;
        entry.status = recomputed == event.sha256Digest
            ? ReceiptVerification.verified
            : ReceiptVerification.mismatch;
      });
      _log(
        'Receipt ${event.transactionId} ${entry.status == ReceiptVerification.verified ? 'VERIFIED' : 'MISMATCH'} '
        '(${event.byteLength} bytes, re-read ×${entry.readCount})',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => entry.status = ReceiptVerification.unreadable);
      _log('Receipt ${event.transactionId} could not be verified: $error');
    }
  }

  Future<void> _dispatchStartCheckout() async {
    final cartId = _cartIdController.text.trim();
    _log('Dispatching StartCheckoutIntent(cartId: "$cartId") via registry');

    final resolution = await widget.registry.dispatch<StartCheckoutIntent, CartModifiedResult>(
      StartCheckoutIntent(cartId: cartId),
    );

    final msg = switch (resolution) {
      MicroCompleted<CartModifiedResult>(:final result) =>
        'Intent Resolved: CartModifiedResult(${result.cartId})',
      MicroCancelled<CartModifiedResult>(:final reason) => 'Intent Cancelled: $reason',
      MicroFaulted<CartModifiedResult>(:final error) => 'Intent Faulted: $error',
    };

    _log(msg);
  }

  Future<void> _dispatchOneClickBuy() async {
    _log('Dispatching OneClickBuyIntent(productId: "item_laptop_pro") via registry');

    final resolution = await widget.registry.dispatch<OneClickBuyIntent, CartModifiedResult>(
      OneClickBuyIntent(productId: 'item_laptop_pro'),
    );

    final msg = switch (resolution) {
      MicroCompleted<CartModifiedResult>(:final result) =>
        '1-Click Resolved: CartModifiedResult(${result.cartId})',
      MicroCancelled<CartModifiedResult>(:final reason) => '1-Click Cancelled: $reason',
      MicroFaulted<CartModifiedResult>(:final error) => '1-Click Faulted: $error',
    };

    _log(msg);
  }

  Future<void> _runZeroCopyIsolateTask() async {
    setState(() {
      _isProcessingConcurrency = true;
      _concurrencyResult = 'Processing zero-copy cryptographic hash in background Isolate...';
    });

    _log('Offloading zero-copy payload to background Isolate...');

    try {
      final envelope = TransferableDataEnvelope.fromMap({
        'cartId': _cartIdController.text.trim(),
        'timestamp': DateTime.now().toIso8601String(),
        'items': [
          {'id': 'item-1', 'price': 99.99},
          {'id': 'item-2', 'price': 49.00},
        ],
      });

      final bytes = envelope.materializeBytes();
      final checksum = await widget.isolateManager.computeSha256Checksum(bytes);

      if (mounted) {
        setState(() {
          _isProcessingConcurrency = false;
          _concurrencyResult = 'Zero-Copy Checksum: $checksum (Thread unblocked)';
        });
        _log('Isolate Task Completed: Checksum $checksum');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessingConcurrency = false;
          _concurrencyResult = 'Isolate Task Failed: $e';
        });
        _log('Isolate Task Error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.resolveSurface(tokens.surfaceBackground),
      appBar: AppBar(
        title: Text(
          'Microfrontend Showcase',
          style: tokens.resolveTypography(tokens.typographyHeadingMd).copyWith(
            color: tokens.resolveSurface(tokens.surfaceOnPrimary),
          ),
        ),
        backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
        foregroundColor: tokens.resolveSurface(tokens.surfaceOnPrimary),
        elevation: tokens.resolveElevation(tokens.elevationNone),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Theme Hot-Swapping Selector
            _buildSectionCard(
              context,
              title: 'W3C Design Token Hot-Swapper',
              subtitle:
                  'Dynamic theme switching via ThemeExtension, dark() preset & fromRemoteJson',
              child: Wrap(
                spacing: tokens.resolveSpacing(tokens.spacingSm),
                runSpacing: tokens.resolveSpacing(tokens.spacingSm),
                children: ThemePreset.values.map((preset) {
                  final isSelected = widget.currentTheme == preset;
                  return ChoiceChip(
                    label: Text(preset.label),
                    selected: isSelected,
                    onSelected: (_) => widget.onThemeChanged(preset),
                    selectedColor: tokens.resolveSurface(tokens.surfacePrimary),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? tokens.resolveSurface(tokens.surfaceOnPrimary)
                          : tokens.resolveSurface(tokens.surfaceTextSecondary),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  );
                }).toList(),
              ),
            ),

            SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),

            // Multi-MFE commerce flow launcher
            _buildSectionCard(
              context,
              title: 'Browse Product Catalog MFE',
              subtitle:
                  'catalog_mfe › checkout_mfe › headless receipt_mfe, federated through MicroFederationRegistry',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'The catalog is loaded on first navigation (fade), product details open as a modal, '
                    'and purchases hand over to checkout purely via contract intents. Every PaymentAuthorized '
                    'event is hashed on a background isolate by the receipt MFE.',
                    style: tokens.resolveTypography(tokens.typographyCaption).copyWith(
                      color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                    ),
                  ),
                  SizedBox(height: tokens.resolveSpacing(tokens.spacingSm)),
                  ElevatedButton.icon(
                    onPressed: () {
                      _log('Navigating to deferred route: ${CatalogRoutes.catalog}');
                      MicroNavigation.of(context).push<void>(CatalogRoutes.catalog);
                    },
                    icon: const Icon(Icons.storefront_outlined),
                    label: const Text('Browse Product Catalog'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
                      foregroundColor: tokens.resolveSurface(tokens.surfaceOnPrimary),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),

            // Federated Routing & Lazy-Loaded MFE
            _buildSectionCard(
              context,
              title: 'Federated Route & MicroBoundary Isolation',
              subtitle:
                  'Deferred module loading, route guards and transient-fault retry recovery',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _cartIdController,
                    decoration: InputDecoration(
                      labelText: 'Cart Parameter',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          tokens.resolveRadius(tokens.radiusSmall),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: tokens.resolveSpacing(tokens.spacingSm)),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            final cartId = _cartIdController.text.trim();
                            final route = CheckoutRoutes.cart(cartId);
                            _log('Navigating to deferred route: $route');
                            MicroNavigation.of(context).push<void>(route);
                          },
                          icon: const Icon(Icons.shopping_bag_outlined),
                          label: const Text('Mount MFE Route'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
                            foregroundColor: tokens.resolveSurface(tokens.surfaceOnPrimary),
                          ),
                        ),
                      ),
                      SizedBox(width: tokens.resolveSpacing(tokens.spacingSm)),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            final cartId = _cartIdController.text.trim();
                            final route = '${CheckoutRoutes.cart(cartId)}?fault=true';
                            _log('Simulating transient route crash at: $route');
                            MicroNavigation.of(context).push<void>(route);
                          },
                          icon: const Icon(Icons.bug_report_outlined),
                          label: const Text('Simulate Transient Fault'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: tokens.resolveSurface(tokens.surfaceSurface),
                            foregroundColor: tokens.resolveSurface(tokens.surfaceTextPrimary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),

            // MicroContractBus Intent Dispatching
            _buildSectionCard(
              context,
              title: 'Pure Dart MicroContractBus',
              subtitle:
                  'Sealed intent routing, interceptors & lazy handler resolution through the registry',
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _dispatchStartCheckout,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Dispatch Checkout Intent'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
                        foregroundColor: tokens.resolveSurface(tokens.surfaceOnPrimary),
                      ),
                    ),
                  ),
                  SizedBox(width: tokens.resolveSpacing(tokens.spacingSm)),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _dispatchOneClickBuy,
                      icon: const Icon(Icons.flash_on),
                      label: const Text('1-Click Buy Intent'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.resolveSurface(tokens.surfaceTextPrimary),
                        side: BorderSide(
                          color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),

            // Zero-Copy Isolate Concurrency
            _buildSectionCard(
              context,
              title: 'Zero-Copy Isolate Concurrency',
              subtitle: 'TransferableTypedData data plane & background worker pool',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      RotationTransition(
                        turns: _animController,
                        child: Icon(
                          Icons.sync,
                          color: tokens.resolveSurface(tokens.surfacePrimary),
                        ),
                      ),
                      SizedBox(width: tokens.resolveSpacing(tokens.spacingSm)),
                      Expanded(
                        child: Text(
                          'Smooth 60fps UI thread active',
                          style: tokens.resolveTypography(tokens.typographyCaption).copyWith(
                            color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                          ),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: _isProcessingConcurrency ? null : _runZeroCopyIsolateTask,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
                          foregroundColor: tokens.resolveSurface(tokens.surfaceOnPrimary),
                        ),
                        child: const Text('Run Isolate Task'),
                      ),
                    ],
                  ),
                  if (_concurrencyResult.isNotEmpty) ...[
                    SizedBox(height: tokens.resolveSpacing(tokens.spacingSm)),
                    Container(
                      padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingSm)),
                      decoration: BoxDecoration(
                        color: tokens.resolveSurface(tokens.surfaceSurface),
                        borderRadius: BorderRadius.circular(
                          tokens.resolveRadius(tokens.radiusSmall),
                        ),
                      ),
                      child: Text(
                        _concurrencyResult,
                        style: TextStyle(
                          fontSize: 12,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: tokens.resolveSurface(tokens.surfaceTextPrimary),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),

            // Verified receipts produced by the headless receipt MFE
            _buildSectionCard(
              context,
              title: 'Verified Isolate Receipts',
              subtitle:
                  'ReceiptGeneratedEvent feed; each SHA-256 is independently recomputed from the cached zero-copy envelope',
              child: _receipts.isEmpty
                  ? Text(
                      'No receipts yet. Authorize a payment in the checkout MFE or use 1-Click Buy.',
                      style: tokens.resolveTypography(tokens.typographyCaption).copyWith(
                        color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final entry in _receipts) _buildReceiptTile(context, entry),
                      ],
                    ),
            ),

            SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),

            // Live Telemetry Log
            _buildSectionCard(
              context,
              title: 'Live Contract Bus Telemetry',
              subtitle: 'MicroTraceInterceptor spans, dispatch latency, events and MicroBoundary fault reports',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Telemetry Events (${_telemetryLogs.length})',
                        style: tokens.resolveTypography(tokens.typographyCaption).copyWith(
                          fontWeight: FontWeight.bold,
                          color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _telemetryLogs.clear();
                          });
                        },
                        child: const Text('Clear Log'),
                      ),
                    ],
                  ),
                  _buildLatencyRow(context),
                  SizedBox(height: tokens.resolveSpacing(tokens.spacingSm)),
                  _buildFaultFeed(context),
                  SizedBox(height: tokens.resolveSpacing(tokens.spacingSm)),
                  Container(
                    height: 140,
                    padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingSm)),
                    decoration: BoxDecoration(
                      color: tokens.resolveSurface(tokens.surfaceSurface),
                      borderRadius: BorderRadius.circular(
                        tokens.resolveRadius(tokens.radiusSmall),
                      ),
                      border: Border.all(
                        color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                      ),
                    ),
                    child: _telemetryLogs.isEmpty
                        ? Center(
                            child: Text(
                              'No telemetry events yet. Dispatch intents or navigate routes above.',
                              style: tokens.resolveTypography(tokens.typographyCaption).copyWith(
                                color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: _telemetryLogs.length,
                            itemBuilder: (context, index) {
                              final entry = _telemetryLogs[index];
                              final color = tokens.resolveSurface(tokens.surfaceTextPrimary);
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 2.0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(entry.icon, size: 14, color: color),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        entry.text,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontFeatures: const [FontFeature.tabularFigures()],
                                          color: color,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLatencyRow(BuildContext context) {
    final tokens = context.tokens;
    final sink = _traceSink;
    final style = tokens.resolveTypography(tokens.typographyCaption).copyWith(
      color: tokens.resolveSurface(tokens.surfaceTextPrimary),
    );
    if (sink == null) {
      return Text('Tracing disabled', style: style);
    }
    final outcomes = sink.outcomeCounts;
    return Wrap(
      spacing: tokens.resolveSpacing(tokens.spacingMd),
      runSpacing: tokens.resolveSpacing(tokens.spacingSm),
      children: [
        Text('Dispatch latency p50 ${formatLatency(sink.p50)}', style: style),
        Text('p95 ${formatLatency(sink.p95)}', style: style),
        Text('Spans ${sink.spans.length}', style: style),
        Text(
          'completed ${outcomes[MicroSpanOutcome.completed]} · '
          'cancelled ${outcomes[MicroSpanOutcome.cancelled]} · '
          'faulted ${outcomes[MicroSpanOutcome.faulted]} · '
          'timed out ${outcomes[MicroSpanOutcome.timedOut]}',
          style: style,
        ),
      ],
    );
  }

  Widget _buildFaultFeed(BuildContext context) {
    final tokens = context.tokens;
    final reports = _faultReporter?.reports ?? const <MicroFaultReport>[];
    final captionStyle = tokens.resolveTypography(tokens.typographyCaption).copyWith(
      color: tokens.resolveSurface(tokens.surfaceTextSecondary),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Fault Reports (${reports.length})',
          style: captionStyle.copyWith(fontWeight: FontWeight.bold),
        ),
        if (reports.isEmpty)
          Text('No MicroBoundary faults reported.', style: captionStyle)
        else
          for (final report in reports.reversed.take(5))
            Row(
              children: [
                Icon(
                  Icons.report_gmailerrorred_outlined,
                  size: 16,
                  color: tokens.resolveSurface(tokens.surfacePrimary),
                ),
                SizedBox(width: tokens.resolveSpacing(tokens.spacingSm)),
                Expanded(
                  child: Text(
                    '${report.mfeId ?? '?'} · ${report.route ?? report.location ?? '?'} · '
                    'retry ${report.retryCount} · ${report.error}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tokens.resolveTypography(tokens.typographyCaption).copyWith(
                      color: tokens.resolveSurface(tokens.surfaceTextPrimary),
                    ),
                  ),
                ),
              ],
            ),
      ],
    );
  }

  Widget _buildReceiptTile(BuildContext context, _ReceiptEntry entry) {
    final tokens = context.tokens;
    final (icon, label) = switch (entry.status) {
      ReceiptVerification.verifying => (Icons.hourglass_top, 'Verifying…'),
      ReceiptVerification.verified => (Icons.verified_outlined, 'Verified'),
      ReceiptVerification.mismatch => (Icons.report_outlined, 'Digest mismatch'),
      ReceiptVerification.unreadable => (Icons.help_outline, 'Unreadable payload'),
    };
    final digest = entry.event.sha256Digest;
    return Padding(
      padding: EdgeInsets.only(bottom: tokens.resolveSpacing(tokens.spacingSm)),
      child: Container(
        padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingSm)),
        decoration: BoxDecoration(
          color: tokens.resolveSurface(tokens.surfaceBackground),
          borderRadius: BorderRadius.circular(tokens.resolveRadius(tokens.radiusSmall)),
          border: Border.all(color: tokens.resolveSurface(tokens.surfaceTextSecondary)),
        ),
        child: Row(
          children: [
            Icon(icon, color: tokens.resolveSurface(tokens.surfacePrimary)),
            SizedBox(width: tokens.resolveSpacing(tokens.spacingSm)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entry.event.transactionId} · $label',
                    style: tokens.resolveTypography(tokens.typographyBodyMd).copyWith(
                      fontWeight: FontWeight.w600,
                      color: tokens.resolveSurface(tokens.surfaceTextPrimary),
                    ),
                  ),
                  Text(
                    'sha256 ${digest.substring(0, 16)}…${digest.substring(digest.length - 8)} · '
                    '${entry.event.byteLength} bytes · envelope read ×${entry.readCount}',
                    style: TextStyle(
                      fontSize: 11,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    final tokens = context.tokens;
    return Material(
      color: tokens.resolveSurface(tokens.surfaceSurface),
      elevation: tokens.resolveElevation(tokens.elevationLow),
      borderRadius: BorderRadius.circular(tokens.resolveRadius(tokens.radiusMedium)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(
            tokens.resolveRadius(tokens.radiusMedium),
          ),
          border: Border.all(
            color: tokens.resolveSurface(tokens.surfaceTextSecondary),
            width: 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: tokens.resolveTypography(tokens.typographyHeadingMd).copyWith(
                color: tokens.resolveSurface(tokens.surfaceTextPrimary),
              ),
            ),
            SizedBox(height: tokens.resolveSpacing(tokens.spacingSm) / 2),
            Text(
              subtitle,
              style: tokens.resolveTypography(tokens.typographyCaption).copyWith(
                color: tokens.resolveSurface(tokens.surfaceTextSecondary),
              ),
            ),
            SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),
            child,
          ],
        ),
      ),
    );
  }
}
