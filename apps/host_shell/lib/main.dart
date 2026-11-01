import 'package:flutter/material.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_concurrency/mfe_concurrency.dart';
import 'package:design_tokens/tokens/default.tokens.g.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:checkout_mfe/checkout_module.dart' deferred as checkout_mfe;

void main() {
  FlutterError.onError = (FlutterErrorDetails details) {
    debugPrint('=== FLUTTER_EXCEPTION ===: ${details.exceptionAsString()}');
    debugPrint(details.stack.toString());
  };

  final bus = MicroContractBus();

  // Register contract handler for checkout intents
  bus.registerIntentHandler<StartCheckoutIntent, CartModifiedResult>((intent) async {
    await checkout_mfe.loadLibrary();
    bus.fireEvent(PaymentAuthorized(transactionId: 'tx_${intent.cartId}_${DateTime.now().millisecondsSinceEpoch}'));
    return MicroCompleted(CartModifiedResult(cartId: intent.cartId));
  });

  bus.registerIntentHandler<OneClickBuyIntent, CartModifiedResult>((intent) async {
    bus.fireEvent(PaymentAuthorized(transactionId: 'oneclick_${intent.productId}_${DateTime.now().millisecondsSinceEpoch}'));
    return MicroCompleted(CartModifiedResult(cartId: 'cart_instant_${intent.productId}'));
  });

  runApp(ShowcaseHostApp(bus: bus));
}

/// Available theme presets for demonstrating dynamic design token hot-swapping.
enum ThemePreset {
  baseline('Default Theme'),
  midnightGold('Midnight Luxury'),
  cyberpunk('Cyberpunk Neon'),
  emeraldForest('Emerald Minimal');

  final String label;
  const ThemePreset(this.label);
}

class ShowcaseHostApp extends StatefulWidget {
  final MicroContractBus bus;

  const ShowcaseHostApp({super.key, required this.bus});

  @override
  State<ShowcaseHostApp> createState() => _ShowcaseHostAppState();
}

class _ShowcaseHostAppState extends State<ShowcaseHostApp> {
  ThemePreset _currentTheme = ThemePreset.baseline;

  MfeDesignTokens _resolveDesignTokens(ThemePreset preset) {
    switch (preset) {
      case ThemePreset.baseline:
        return MfeDesignTokens.baseline();
      case ThemePreset.midnightGold:
        return MfeDesignTokens.fromRemoteJson({
          'semantic.surface.primary': '#1E1E2E',
          'semantic.surface.surface': '#2D2D44',
          'semantic.surface.background': '#12121A',
          'semantic.surface.text.primary': '#FFD700',
          'semantic.surface.text.secondary': '#C0C0C0',
          'semantic.spacing.md': '18px',
          'semantic.radius.medium': '14px',
        });
      case ThemePreset.cyberpunk:
        return MfeDesignTokens.fromRemoteJson({
          'semantic.surface.primary': '#FF007F',
          'semantic.surface.surface': '#00F0FF',
          'semantic.surface.background': '#0D0221',
          'semantic.surface.text.primary': '#FFFFFF',
          'semantic.surface.text.secondary': '#00F0FF',
          'semantic.spacing.md': '20px',
          'semantic.radius.medium': '4px',
        });
      case ThemePreset.emeraldForest:
        return MfeDesignTokens.fromRemoteJson({
          'semantic.surface.primary': '#2E7D32',
          'semantic.surface.surface': '#E8F5E9',
          'semantic.surface.background': '#F1F8E9',
          'semantic.surface.text.primary': '#1B5E20',
          'semantic.surface.text.secondary': '#388E3C',
          'semantic.spacing.md': '16px',
          'semantic.radius.medium': '16px',
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _resolveDesignTokens(_currentTheme);

    final isDark = _currentTheme == ThemePreset.midnightGold || _currentTheme == ThemePreset.cyberpunk;

    return MaterialApp(
      title: 'MFE Architecture Showcase',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
          seedColor: tokens.resolveSurface(tokens.surfacePrimary),
          brightness: isDark ? Brightness.dark : Brightness.light,
          surface: tokens.resolveSurface(tokens.surfaceSurface),
        ),
        scaffoldBackgroundColor: tokens.resolveSurface(tokens.surfaceBackground),
        extensions: [tokens],
      ),
      home: ShowcaseDashboard(
        bus: widget.bus,
        currentTheme: _currentTheme,
        onThemeChanged: (preset) {
          setState(() {
            _currentTheme = preset;
          });
        },
      ),
      onGenerateRoute: (settings) {
        if (settings.name?.startsWith('/checkout') ?? false) {
          return MaterialPageRoute<dynamic>(
            settings: settings,
            builder: (context) => FutureBuilder<void>(
              future: checkout_mfe.loadLibrary(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done) {
                  final scope = DefaultMicroScope(bus: widget.bus);
                  final federation = checkout_mfe.$CheckoutModuleFederation(scope);
                  return federation.handleRoute(settings.name!, context) ??
                      const Scaffold(body: Center(child: Text('Route not found')));
                }
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              },
            ),
          );
        }
        return null;
      },
    );
  }
}

class ShowcaseDashboard extends StatefulWidget {
  final MicroContractBus bus;
  final ThemePreset currentTheme;
  final ValueChanged<ThemePreset> onThemeChanged;

  const ShowcaseDashboard({
    super.key,
    required this.bus,
    required this.currentTheme,
    required this.onThemeChanged,
  });

  @override
  State<ShowcaseDashboard> createState() => _ShowcaseDashboardState();
}

class _ShowcaseDashboardState extends State<ShowcaseDashboard> with SingleTickerProviderStateMixin {
  final List<String> _telemetryLogs = [];
  final TextEditingController _cartIdController = TextEditingController(text: 'cart_premium_99');
  bool _isProcessingConcurrency = false;
  String _concurrencyResult = '';
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    // Listen to all contract bus events live
    widget.bus.on<MicroEvent>().listen((event) {
      if (mounted) {
        setState(() {
          if (event is PaymentAuthorized) {
            _telemetryLogs.insert(
              0,
              '[${DateTime.now().toIso8601String().substring(11, 19)}] PaymentAuthorized: ${event.transactionId}',
            );
          } else {
            _telemetryLogs.insert(
              0,
              '[${DateTime.now().toIso8601String().substring(11, 19)}] Event: ${event.runtimeType}',
            );
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    _cartIdController.dispose();
    super.dispose();
  }

  void _log(String message) {
    setState(() {
      _telemetryLogs.insert(
        0,
        '[${DateTime.now().toIso8601String().substring(11, 19)}] $message',
      );
    });
  }

  Future<void> _dispatchStartCheckout() async {
    final cartId = _cartIdController.text.trim();
    _log('Dispatching StartCheckoutIntent(cartId: "$cartId")');

    final resolution = await widget.bus.dispatch<StartCheckoutIntent, CartModifiedResult>(
      StartCheckoutIntent(cartId: cartId),
    );

    final msg = switch (resolution) {
      MicroCompleted<CartModifiedResult>(:final result) => 'Intent Resolved: CartModifiedResult(${result.cartId})',
      MicroCancelled<CartModifiedResult>(:final reason) => 'Intent Cancelled: $reason',
      MicroFaulted<CartModifiedResult>(:final error) => 'Intent Faulted: $error',
    };

    _log(msg);
  }

  Future<void> _dispatchOneClickBuy() async {
    _log('Dispatching OneClickBuyIntent(productId: "item_laptop_pro")');

    final resolution = await widget.bus.dispatch<OneClickBuyIntent, CartModifiedResult>(
      OneClickBuyIntent(productId: 'item_laptop_pro'),
    );

    final msg = switch (resolution) {
      MicroCompleted<CartModifiedResult>(:final result) => '1-Click Resolved: CartModifiedResult(${result.cartId})',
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
      final checksum = await IsolateManager.instance.computeSha256Checksum(bytes);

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
          style: TextStyle(
            color: tokens.resolveSurface(tokens.surfaceTextPrimary),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
        elevation: 0,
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
              subtitle: 'Dynamic theme switching via ThemeExtension & fromRemoteJson',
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
                          ? tokens.resolveSurface(tokens.surfaceTextPrimary)
                          : tokens.resolveSurface(tokens.surfaceTextSecondary),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  );
                }).toList(),
              ),
            ),

            SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),

            // Federated Routing & Lazy-Loaded MFE
            _buildSectionCard(
              context,
              title: 'Federated Route & MicroBoundary Isolation',
              subtitle: 'Deferred module loading with compile-time regex route matching',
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
                            _log('Navigating to deferred route: /checkout/$cartId');
                            Navigator.of(context).pushNamed('/checkout/$cartId');
                          },
                          icon: const Icon(Icons.shopping_bag_outlined),
                          label: const Text('Mount MFE Route'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
                            foregroundColor: tokens.resolveSurface(tokens.surfaceTextPrimary),
                          ),
                        ),
                      ),
                      SizedBox(width: tokens.resolveSpacing(tokens.spacingSm)),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            final cartId = _cartIdController.text.trim();
                            _log('Simulating route crash at: /checkout/$cartId?fault=true');
                            Navigator.of(context).pushNamed('/checkout/$cartId?fault=true');
                          },
                          icon: const Icon(Icons.bug_report_outlined),
                          label: const Text('Simulate Fault'),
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
              subtitle: 'Sealed intent routing & exhaustive pattern matching',
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _dispatchStartCheckout,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Dispatch Checkout Intent'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
                        foregroundColor: tokens.resolveSurface(tokens.surfaceTextPrimary),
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
                          style: TextStyle(
                            color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                            fontSize: 13,
                          ),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: _isProcessingConcurrency ? null : _runZeroCopyIsolateTask,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
                          foregroundColor: tokens.resolveSurface(tokens.surfaceTextPrimary),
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
                          fontFamily: 'monospace',
                          color: tokens.resolveSurface(tokens.surfaceTextPrimary),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),

            // Live Telemetry Log
            _buildSectionCard(
              context,
              title: 'Live Contract Bus Telemetry',
              subtitle: 'Real-time event stream and intent audit log',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Telemetry Events (${_telemetryLogs.length})',
                        style: TextStyle(
                          fontSize: 12,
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
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: _telemetryLogs.length,
                            itemBuilder: (context, index) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 2.0),
                                child: Text(
                                  _telemetryLogs[index],
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontFamily: 'monospace',
                                    color: tokens.resolveSurface(tokens.surfaceTextPrimary),
                                  ),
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

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    final tokens = context.tokens;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
      decoration: BoxDecoration(
        color: tokens.resolveSurface(tokens.surfaceSurface),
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
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: tokens.resolveSurface(tokens.surfaceTextPrimary),
            ),
          ),
          SizedBox(height: tokens.resolveSpacing(tokens.spacingSm) / 2),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: tokens.resolveSurface(tokens.surfaceTextSecondary),
            ),
          ),
          SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),
          child,
        ],
      ),
    );
  }
}
