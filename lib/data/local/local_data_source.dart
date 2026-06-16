import 'dart:convert';
import '../../core/models/form_data_model.dart';
import '../../core/models/sync_status.dart';
import '../models/audit_models.dart';
import 'database_helper.dart';

class LocalDataSource {
  final DatabaseHelper _databaseHelper;

  LocalDataSource(this._databaseHelper);

  Future<void> saveForm(FormDataModel form) async {
    await _databaseHelper.insertOrUpdateForm(form.toMap());
  }

  Future<List<FormDataModel>> getAllForms() async {
    final maps = await _databaseHelper.getForms();
    return maps.map((map) => FormDataModel.fromMap(map)).toList();
  }

  Future<List<FormDataModel>> getUnsyncedForms() async {
    final maps = await _databaseHelper.getUnsyncedForms();
    return maps.map((map) => FormDataModel.fromMap(map)).toList();
  }

  Future<void> updateSyncStatus(String id, SyncStatus status) async {
    await _databaseHelper.updateFormSyncStatus(id, status.name);
  }

  Future<void> deleteForm(String id) async {
    await _databaseHelper.deleteForm(id);
  }

  // Audit submission methods
  Future<void> saveAuditSubmission(AuditSubmission audit) async {
    final auditMap = {
      'id': audit.id,
      'scheme_id': audit.schemeId,
      'scheme_name': audit.schemeName,
      'location_name': audit.locationName,
      'latitude': audit.latitude,
      'longitude': audit.longitude,
      'field_values': jsonEncode(audit.fieldValues),
      'images': jsonEncode(audit.images.map((img) => img.toJson()).toList()),
      'status': audit.status,
      'created_at': audit.createdAt.millisecondsSinceEpoch,
      'submitted_at': audit.submittedAt?.millisecondsSinceEpoch,
      'reviewed_at': audit.reviewedAt?.millisecondsSinceEpoch,
      'reviewed_by': audit.reviewedBy,
      'notes': audit.notes,
      'user_id': audit.userId,
      'sync_status': 'pending', // Always save as pending initially
    };
    await _databaseHelper.insertOrUpdateAuditSubmission(auditMap);
  }

  Future<List<AuditSubmission>> getAllAuditSubmissions() async {
    final maps = await _databaseHelper.getAuditSubmissions();
    return maps.map((map) => _mapToAuditSubmission(map)).toList();
  }

  Future<List<AuditSubmission>> getUnsyncedAuditSubmissions() async {
    final maps = await _databaseHelper.getUnsyncedAuditSubmissions();
    return maps.map((map) => _mapToAuditSubmission(map)).toList();
  }

  Future<void> updateAuditSyncStatus(String id, SyncStatus status) async {
    await _databaseHelper.updateAuditSubmissionSyncStatus(id, status.name);
  }

  Future<void> deleteAuditSubmission(String id) async {
    await _databaseHelper.deleteAuditSubmission(id);
  }

  Future<AuditSubmission?> getAuditSubmission(String id) async {
    final map = await _databaseHelper.getAuditSubmission(id);
    return map != null ? _mapToAuditSubmission(map) : null;
  }

  AuditSubmission _mapToAuditSubmission(Map<String, dynamic> map) {
    final imagesJson = jsonDecode(map['images'] as String) as List;
    final images = imagesJson
        .map((img) => CapturedImage.fromJson(img))
        .toList();

    return AuditSubmission(
      id: map['id'],
      schemeId: map['scheme_id'],
      schemeName: map['scheme_name'],
      locationName: map['location_name'],
      latitude: map['latitude'],
      longitude: map['longitude'],
      fieldValues: jsonDecode(map['field_values']),
      images: images,
      status: map['status'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
      submittedAt: map['submitted_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['submitted_at'])
          : null,
      reviewedAt: map['reviewed_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['reviewed_at'])
          : null,
      reviewedBy: map['reviewed_by'],
      notes: map['notes'],
      userId: map['user_id'],
    );
  }
}
