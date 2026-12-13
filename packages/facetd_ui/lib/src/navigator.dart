/// Renderer-independent navigation contract consumed by shared [FacetdViewController]s.
abstract interface class FacetdNavigator {
  /// Pushes [location] onto the active navigation stack.
  Future<void> push(String location);

  /// Replaces/navigates directly to [location].
  void go(String location);

  /// Pops the current route if possible.
  void pop();

  /// Whether a route can be popped.
  bool get canPop;

  /// The current active URI/path location.
  String get currentLocation;
}

/// Callback-backed [FacetdNavigator] for tests and renderer bridges.
final class CallbackFacetdNavigator implements FacetdNavigator {
  final Future<void> Function(String location) _onPush;
  final void Function(String location) _onGo;
  final void Function() _onPop;
  final bool Function() _canPop;
  final String Function() _currentLocation;

  const CallbackFacetdNavigator({
    required this._onPush,
    required this._onGo,
    required this._onPop,
    required this._canPop,
    required this._currentLocation,
  });

  @override
  Future<void> push(String location) => _onPush(location);

  @override
  void go(String location) => _onGo(location);

  @override
  void pop() => _onPop();

  @override
  bool get canPop => _canPop();

  @override
  String get currentLocation => _currentLocation();
}
