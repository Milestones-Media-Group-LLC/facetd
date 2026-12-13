/// Thrown by `MicroFederationRegistry` when an unknown MFE id is requested.
class UnknownFacetdException implements Exception {
  final String mfeId;
  const UnknownFacetdException(this.mfeId);

  @override
  String toString() =>
      'UnknownFacetdException: no FacetdBundleRegistration registered for "$mfeId".';
}

/// Thrown when an MFE's contract requirements are not satisfied by the
/// registry's `providedContracts`.
class FacetdIncompatibleContractException implements Exception {
  final String mfeId;

  /// Contract name, e.g. `checkout`.
  final String contract;

  /// The unsatisfied semver constraint, e.g. `^2.0.0`.
  final String requiredVersion;

  /// The version the host provides, or `null` when it provides none.
  final String? providedVersion;

  const FacetdIncompatibleContractException(
    this.mfeId,
    this.contract,
    this.requiredVersion,
    this.providedVersion,
  );

  @override
  String toString() =>
      'FacetdIncompatibleContractException: "$mfeId" requires "$contract" $requiredVersion, but ${providedVersion ?? "none"} is provided.';
}
