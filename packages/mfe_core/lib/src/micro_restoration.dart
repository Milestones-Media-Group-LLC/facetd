import 'package:flutter/widgets.dart';

/// Restorable-state hook for MFE route widgets: a [State] with
/// [RestorationMixin] whose [restorationId] is keyed by the enclosing route
/// (e.g. `micro:/catalog/product/p-watch:quantity`), so every MFE route
/// restores its own [RestorableProperty]s independently after process death
/// or a route rebuild.
///
/// Restoration only happens when the host enables it (`MaterialApp.router`
/// with `restorationScopeId` and `MicroRouterConfig(restorationScopeId:)`);
/// otherwise the properties simply hold their in-memory values.
///
/// ```dart
/// class _QuantityState extends MicroRestorableState<Quantity> {
///   final _quantity = RestorableInt(1);
///
///   @override
///   String get restorationKey => 'quantity';
///
///   @override
///   void restoreState(RestorationBucket? oldBucket, bool initialRestore) =>
///       registerForRestoration(_quantity, 'value');
/// }
/// ```
abstract class MicroRestorableState<T extends StatefulWidget> extends State<T>
    with RestorationMixin<T> {
  /// Distinguishes several restorable widgets on the same route.
  String get restorationKey;

  @override
  String? get restorationId {
    final routeName = ModalRoute.of(context)?.settings.name;
    return routeName == null
        ? 'micro:$restorationKey'
        : 'micro:$routeName:$restorationKey';
  }
}
