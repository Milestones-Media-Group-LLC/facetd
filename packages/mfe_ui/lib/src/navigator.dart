/// Renderer-independent navigation contract consumed by shared [MfeViewController]s.
abstract interface class MfeNavigator {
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

/// Callback-backed [MfeNavigator] for tests and renderer bridges.
final class CallbackMfeNavigator implements MfeNavigator {
  final Future<void> Function(String location) _onPush;
  final void Function(String location) _onGo;
  final void Function() _onPop;
  final bool Function() _canPop;
  final String Function() _currentLocation;

  const CallbackMfeNavigator({
    required Future<void> Function(String location) onPush,
    required void Function(String location) onGo,
    required void Function() onPop,
    required bool Function() canPop,
    required String Function() currentLocation,
  }) : _onPush = onPush,
       _onGo = onGo,
       _onPop = onPop,
       _canPop = canPop,
       _currentLocation = currentLocation;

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
