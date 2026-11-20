import 'package:flutter/material.dart';
import 'package:mfe_annotations/mfe_annotations.dart';

/// Page-API counterpart of the transition-aware routes emitted for
/// `@MicroRoute(transition:)`: generated `buildPage` returns a [MicroPage]
/// whose route animates exactly like the generated `onGenerateRoute` route.
class MicroPage<T> extends Page<T> {
  /// The (already `MicroBoundary`-wrapped) route content.
  final Widget child;

  final MicroTransition transition;

  const MicroPage({
    required this.child,
    this.transition = MicroTransition.native,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  /// Whether the route is presented as a fullscreen dialog.
  bool get fullscreenDialog => transition == MicroTransition.modal;

  @override
  Route<T> createRoute(BuildContext context) => switch (transition) {
    MicroTransition.native => MaterialPageRoute<T>(
      settings: this,
      builder: (context) => child,
    ),
    MicroTransition.fade => PageRouteBuilder<T>(
      settings: this,
      transitionDuration: const Duration(milliseconds: 250),
      reverseTransitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
    MicroTransition.modal => PageRouteBuilder<T>(
      settings: this,
      fullscreenDialog: true,
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
                .animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
            child: child,
          ),
    ),
    MicroTransition.none => PageRouteBuilder<T>(
      settings: this,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (context, animation, secondaryAnimation) => child,
    ),
  };
}
