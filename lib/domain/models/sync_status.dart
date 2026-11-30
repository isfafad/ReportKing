/// Synchronization status of a local logbook item against GitHub.
enum SyncStatus {
  pending('Pending Push'),
  synced('Synced'),
  failed('Failed');

  const SyncStatus(this.label);
  final String label;

  static SyncStatus fromNameOrDefault(String? name) {
    return SyncStatus.values.firstWhere(
      (e) => e.name == name,
      orElse: () => SyncStatus.pending,
    );
  }
}
