import 'package:meta/meta_meta.dart';

/// Indicates how an MFE route should transition when presented.
enum MicroTransition {
  /// The default transition (e.g., slide from right on iOS, fade/scale on Android).
  native,

  /// A fade transition.
  fade,

  /// A modal bottom sheet transition.
  modal,

  /// No transition animation.
  none,
}

/// Annotation indicating a class is a MicroFrontend module definition.
@Target({TargetKind.classType})
class MicroFrontend {
  /// The unique string identifier for this MFE.
  final String id;

  const MicroFrontend(this.id);
}

/// Annotation indicating a static method or class acts as a route within a MicroFrontend.
@Target({TargetKind.classType, TargetKind.method})
class MicroRoute {
  /// The path for this route (e.g., '/checkout' or '/product/:id').
  final String path;

  /// The transition to use when navigating to this route.
  final MicroTransition transition;

  const MicroRoute(this.path, {this.transition = MicroTransition.native});
}

/// Annotation indicating a constructor parameter is mapped from a route path segment.
@Target({TargetKind.parameter})
class PathParam {
  /// The name of the path parameter (e.g., 'id' for '/product/:id').
  final String? name;

  const PathParam([this.name]);
}

/// Annotation indicating a constructor parameter is mapped from a query string parameter.
@Target({TargetKind.parameter})
class QueryParam {
  /// The name of the query parameter.
  final String? name;

  const QueryParam([this.name]);
}
