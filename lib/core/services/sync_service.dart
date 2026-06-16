import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../models/sync_status.dart';
import '../../data/local/local_data_source.dart';
import '../../data/remote/api_service.dart';

class SyncService {
  final LocalDataSource _localDataSource;
  final ApiService _apiService;

  SyncService(this._localDataSource, this._apiService);

  Future<void> syncUnsyncedForms() async {
    // Check connectivity first
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) {
      return; // Offline, can't sync
    }

    final pendingForms = await _localDataSource.getUnsyncedForms();
    if (pendingForms.isEmpty) return;

    for (final form in pendingForms) {
      try {
        final success = await _apiService.offlineFormSubmitForm(form);
        if (success) {
          await _localDataSource.updateSyncStatus(form.id, SyncStatus.synced);
        } else {
          await _localDataSource.updateSyncStatus(form.id, SyncStatus.failed);
        }
      } catch (e) {
        await _localDataSource.updateSyncStatus(form.id, SyncStatus.failed);
      }
    }
  }

  Future<void> syncUnsyncedAuditSubmissions() async {
    // Check connectivity first
    final connectivityResult = await Connectivity().checkConnectivity();
    final hasConnection = connectivityResult.any(
      (r) => r != ConnectivityResult.none,
    );
    if (!hasConnection) {
      debugPrint('Sync skipped: No internet connection');
      return; // Offline, can't sync
    }

    final pendingAudits = await _localDataSource.getUnsyncedAuditSubmissions();
    debugPrint('Found ${pendingAudits.length} pending audits to sync');

    if (pendingAudits.isEmpty) return;

    for (final audit in pendingAudits) {
      try {
        debugPrint('Attempting to sync audit: ${audit.id}');
        final success = await _apiService.auditFormSubmitAudit(audit);
        if (success) {
          debugPrint('Successfully synced audit: ${audit.id}');
          await _localDataSource.updateAuditSyncStatus(
            audit.id,
            SyncStatus.synced,
          );
        } else {
          debugPrint('Failed to sync audit: ${audit.id}');
          await _localDataSource.updateAuditSyncStatus(
            audit.id,
            SyncStatus.failed,
          );
        }
      } catch (e) {
        debugPrint('Exception while syncing audit ${audit.id}: $e');
        await _localDataSource.updateAuditSyncStatus(
          audit.id,
          SyncStatus.failed,
        );
      }
    }
  }
}
