import 'package:facetd_ui/facetd_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Host-registered video playback renderer resolved from `MicroScope`.
///
/// Register via `scope.registerSingleton<FacetdFlutterVideoDelegate>(...)`.
abstract interface class FacetdFlutterVideoDelegate {
  Widget buildVideo(BuildContext context, FacetdVideo node);
}

/// Host-registered audio playback renderer resolved from `MicroScope`.
///
/// Register via `scope.registerSingleton<FacetdFlutterAudioDelegate>(...)`.
abstract interface class FacetdFlutterAudioDelegate {
  Widget buildAudio(BuildContext context, FacetdAudio node);
}
