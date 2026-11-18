import 'package:flutter/widgets.dart';
import 'package:mfe_core/mfe_core.dart';

/// Dashboard panel that lists every MFE the loader has observed.
///
/// Shows current load state and the last error (if any). Fed by the
/// existing [MfeLoader.reports] stream; does not change matching or
/// loading behavior.
class MfeBundlesPanel extends StatefulWidget {
  const MfeBundlesPanel({required this.loader, super.key});

  final MfeLoader loader;

  @override
  State<MfeBundlesPanel> createState() => _MfeBundlesPanelState();
}

class _MfeBundlesPanelState extends State<MfeBundlesPanel> {
  final _last = <String, MfeLoadReport>{};

  @override
  void initState() {
    super.initState();
    widget.loader.reports.listen((report) {
      if (!mounted) return;
      setState(() => _last[report.mfeId] = report);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ids = _last.keys.toList()..sort();
    if (ids.isEmpty) {
      return const Text('No MFE load activity yet.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final id in ids)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(_line(id, _last[id]!)),
          ),
      ],
    );
  }

  String _line(String id, MfeLoadReport report) {
    final state = widget.loader.stateOf(id).value;
    final error = report.error;
    final errorText = error == null ? '' : ' — $error';
    return '$id: ${state.runtimeType} (${report.signal.name})$errorText';
  }
}
