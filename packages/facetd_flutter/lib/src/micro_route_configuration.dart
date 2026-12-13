part of 'micro_router.dart';

/// A URL-addressable location in the federated app: path plus query string,
/// independent of scheme/host so web URLs and mobile `RouteInformation`
/// resolve identically.
@immutable
class MicroRouteConfiguration {
  /// Normalized location: always an absolute path, query kept verbatim
  /// (still percent-encoded), no scheme, host or fragment.
  final Uri uri;

  MicroRouteConfiguration(Uri uri) : uri = _normalize(uri);

  /// Parses a location such as `/catalog/product/p-2?ref=home`.
  factory MicroRouteConfiguration.parse(String location) =>
      MicroRouteConfiguration(Uri.parse(location));

  /// The path, e.g. `/catalog/product/p-2`.
  String get path => uri.path;

  /// Decoded query parameters (last value wins for repeated keys).
  Map<String, String> get queryParameters => uri.queryParameters;

  /// `path?query`, the value used as route name, page key and restoration id.
  String get location => uri.toString();

  static Uri _normalize(Uri uri) {
    final path = uri.path.isEmpty
        ? '/'
        : (uri.path.startsWith('/') ? uri.path : '/${uri.path}');
    return Uri(path: path, query: uri.query.isEmpty ? null : uri.query);
  }

  @override
  bool operator ==(Object other) =>
      other is MicroRouteConfiguration && other.location == location;

  @override
  int get hashCode => location.hashCode;

  @override
  String toString() => 'MicroRouteConfiguration($location)';
}

/// Converts platform [RouteInformation] (browser URL, Android/iOS deep link)
/// to and from [MicroRouteConfiguration].
class MicroRouteInformationParser
    extends RouteInformationParser<MicroRouteConfiguration> {
  const MicroRouteInformationParser();

  @override
  Future<MicroRouteConfiguration> parseRouteInformation(
    RouteInformation routeInformation,
  ) => SynchronousFuture<MicroRouteConfiguration>(
    MicroRouteConfiguration(routeInformation.uri),
  );

  @override
  RouteInformation restoreRouteInformation(
    MicroRouteConfiguration configuration,
  ) => RouteInformation(uri: configuration.uri);
}

/// Expands a deep-linked location into the full page stack it should open
/// with (bottom first), e.g. `/catalog/product/p-2` →
/// `[/, /catalog, /catalog/product/p-2]`, so back navigation is meaningful
/// after a cold start.
typedef MicroStackBuilder = List<MicroRouteConfiguration> Function(
  MicroRouteConfiguration target,
);

/// Builds host-owned (non-MFE) screens such as the dashboard at `/`. Return
/// `null` for locations the host does not own.
typedef MicroHostPageBuilder = Widget? Function(
  BuildContext context,
  MicroRouteConfiguration location,
);

/// Customizes the widget rendered when static ACL evaluation denies a route.
typedef MicroCapabilityDeniedBuilder = Widget Function(
  BuildContext context,
  MicroRouteConfiguration location,
  Set<String> missing,
  Set<String> explicitlyDenied,
);
