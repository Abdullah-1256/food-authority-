enum SyncStatus { pending, inProgress, synced, failed, cancelled }

extension SyncStatusX on SyncStatus {
  String get name {
    switch (this) {
      case SyncStatus.pending:
        return 'pending';
      case SyncStatus.inProgress:
        return 'in_progress';
      case SyncStatus.synced:
        return 'synced';
      case SyncStatus.failed:
        return 'failed';
      case SyncStatus.cancelled:
        return 'cancelled';
    }
  }

  static SyncStatus fromString(String status) {
    switch (status) {
      case 'synced':
        return SyncStatus.synced;
      case 'failed':
        return SyncStatus.failed;
      case 'in_progress':
        return SyncStatus.inProgress;
      case 'cancelled':
        return SyncStatus.cancelled;
      case 'pending':
      default:
        return SyncStatus.pending;
    }
  }
}
