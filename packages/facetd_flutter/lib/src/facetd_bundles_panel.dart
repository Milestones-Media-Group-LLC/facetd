import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

/// Dashboard panel that lists every MFE the loader has observed.
///
/// Shows current load state and the last error (if any). Fed by the
/// existing [FacetdLoader.reports] stream; does not change matching or
/// loading behavior.
class FacetdBundlesPanel extends StatefulWidget {
  const FacetdBundlesPanel({
    required this.loader,
    this.mfeIds = const [],
    this.onRetry,
    super.key,
  });

  final FacetdLoader loader;
  final List<String> mfeIds;
  final void Function(String mfeId)? onRetry;

  @override
  State<FacetdBundlesPanel> createState() => _FacetdBundlesPanelState();
}

class _FacetdBundlesPanelState extends State<FacetdBundlesPanel> {
  final _last = <String, FacetdLoadReport>{};
  StreamSubscription<FacetdLoadReport>? _sub;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant FacetdBundlesPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loader != widget.loader) {
      _sub?.cancel();
      _subscribe();
    }
  }

  void _subscribe() {
    _sub = widget.loader.reports.listen((report) {
      if (!mounted) return;
      setState(() => _last[report.mfeId] = report);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ids = {...widget.mfeIds, ..._last.keys}.toList()..sort();
    if (ids.isEmpty) {
      return const Text('No MFE load activity yet.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final id in ids)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(_line(id, _last[id])),
                if (widget.loader.stateOf(id).value is FacetdLoadFailed &&
                    widget.onRetry != null)
                  TextButton(
                    key: Key('retry_$id'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => widget.onRetry!(id),
                    child: const Text('Retry'),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  String _line(String id, FacetdLoadReport? report) {
    final state = widget.loader.stateOf(id).value;
    final label = switch (state) {
      FacetdIdle() => 'FacetdIdle',
      FacetdLoading() => 'FacetdLoading',
      FacetdLoaded() => 'FacetdLoaded',
      FacetdLoadFailed() => 'FacetdLoadFailed',
    };
    if (report == null) {
      if (state is FacetdLoadFailed) {
        return '$id: $label — ${state.error}';
      }
      return '$id: $label';
    }
    final error = report.error;
    final errorText = error == null ? '' : ' — $error';
    return '$id: $label (${report.signal.name})$errorText';
  }
}
