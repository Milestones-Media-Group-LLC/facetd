import 'package:flutter/material.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'micro_scope.dart';

/// A fault-isolating boundary that wraps a MicroFrontend route.
/// It catches errors that happen in its subtree and displays a fallback UI
/// without taking down the whole application.
class MicroBoundary<I extends MicroIntent, R extends MicroResult>
    extends StatefulWidget {
  final MicroScope scope;
  final Widget child;
  final WidgetBuilder? fallbackBuilder;
  final VoidCallback? onMount;
  final VoidCallback? onUnmount;

  const MicroBoundary({
    Key? key,
    required this.scope,
    required this.child,
    this.fallbackBuilder,
    this.onMount,
    this.onUnmount,
  }) : super(key: key);

  @override
  State<MicroBoundary<I, R>> createState() => _MicroBoundaryState<I, R>();
}

class _MicroBoundaryState<I extends MicroIntent, R extends MicroResult>
    extends State<MicroBoundary<I, R>> {
  bool _hasError = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    widget.onMount?.call();
  }

  @override
  void dispose() {
    widget.onUnmount?.call();
    widget.scope.dispose();
    super.dispose();
  }

  void _handleError(Object e, StackTrace s) {
    if (!mounted) return;
    setState(() {
      _hasError = true;
      _error = e;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      if (widget.fallbackBuilder != null) {
        return widget.fallbackBuilder!(context);
      }
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Material(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'MicroFrontend Error',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _error.toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return _ErrorBoundary(onError: _handleError, child: widget.child);
  }
}

class _ErrorBoundary extends StatefulWidget {
  final Widget child;
  final void Function(Object error, StackTrace stackTrace) onError;

  const _ErrorBoundary({required this.child, required this.onError});

  @override
  State<_ErrorBoundary> createState() => _ErrorBoundaryState();
}

class _ErrorBoundaryState extends State<_ErrorBoundary> {
  late ErrorWidgetBuilder _originalErrorBuilder;

  @override
  void initState() {
    super.initState();
    _originalErrorBuilder = ErrorWidget.builder;
    ErrorWidget.builder = _customErrorBuilder;
  }

  @override
  void dispose() {
    if (ErrorWidget.builder == _customErrorBuilder) {
      ErrorWidget.builder = _originalErrorBuilder;
    }
    super.dispose();
  }

  Widget _customErrorBuilder(FlutterErrorDetails details) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onError(details.exception, details.stack ?? StackTrace.empty);
      }
    });
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
