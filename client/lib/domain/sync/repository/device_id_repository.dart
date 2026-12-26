/// Garde l’identifiant de l’appareil, que portent ses HLC et ses opérations.
abstract interface class DeviceIdRepository {
  /// Crée l’identifiant (un ULID) au premier appel, puis renvoie toujours le
  /// même (CLAUDE.md §7).
  Future<String> findOrCreateDeviceId();
}
