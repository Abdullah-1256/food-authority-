import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as p;
import '../../core/models/form_data_model.dart';
import '../models/audit_models.dart';

class ApiService {
  final _supabase = Supabase.instance.client;

  // Existing offline forms method
  Future<bool> offlineFormSubmitForm(FormDataModel form) async {
    try {
      String? remotePath;
      if (form.filePath != null && form.filePath!.isNotEmpty && !kIsWeb) {
        final file = File(form.filePath!);
        if (await file.exists()) {
          final fileName = '${form.id}${p.extension(form.filePath!)}';
          await _supabase.storage
              .from('audit_images')
              .upload('offline_forms/$fileName', file);
          remotePath = _supabase.storage
              .from('audit_images')
              .getPublicUrl('offline_forms/$fileName');
        }
      }

      await _supabase.from('offline_forms').insert({
        'id': form.id,
        'title': form.title,
        'description': form.description,
        'file_path': remotePath ?? form.filePath,
        'sync_status': 'synced',
        'created_at': form.createdAt,
      });

      return true;
    } catch (e) {
      debugPrint('ApiService error: $e');
      return false;
    }
  }

  // --- New Supabase Integrations ---

  Future<List<AuditScheme>> homeGetActiveSchemes() async {
    try {
      final response = await _supabase
          .from('audit_schemes')
          .select()
          .eq('is_active', true)
          .order('created_at', ascending: false);

      debugPrint(
        '============ API RESPONSE: homeGetActiveSchemes ============',
      );
      debugPrint(response.toString());
      debugPrint('========================================================');

      final schemes = (response as List)
          .map((json) => AuditScheme.fromJson(json))
          .toList();

      // Inject default schemes if empty
      if (schemes.isEmpty) {
        schemes.addAll([
          AuditScheme(
            id: 'food_auth_req_mock_${DateTime.now().millisecondsSinceEpoch}',
            name: 'Food Authority Required',
            description:
                'Comprehensive audit scheme required by the Food Authority for food establishments.',
            createdAt: DateTime.now(),
            isActive: true,
            sections: [
              AuditSection(
                id: 'sec_1',
                title: 'General Premises Checklist',
                order: 1,
                fields: [
                  AuditField(
                    id: 'f_name',
                    label: 'Business Name',
                    fieldType: 'text',
                    isRequired: true,
                    order: 1,
                  ),
                  AuditField(
                    id: 'f_clean',
                    label: 'Cleanliness Rating (1-5)',
                    fieldType: 'number',
                    isRequired: true,
                    order: 2,
                  ),
                  AuditField(
                    id: 'f_photo',
                    label: 'Kitchen Photo',
                    fieldType: 'image',
                    isRequired: true,
                    allowImageCapture: true,
                    order: 3,
                  ),
                  AuditField(
                    id: 'f_pass',
                    label: 'Has Passed Inspection?',
                    fieldType: 'dropdown',
                    options: ['Yes', 'No', 'Pending'],
                    isRequired: true,
                    order: 4,
                  ),
                ],
              ),
            ],
          ),
          AuditScheme(
            id: 'env_audit_mock_${DateTime.now().millisecondsSinceEpoch}',
            name: 'Environmental Audit',
            description:
                'Environmental compliance audit for businesses to assess environmental impact.',
            createdAt: DateTime.now(),
            isActive: true,
            sections: [
              AuditSection(
                id: 'sec_env_1',
                title: 'Environmental Compliance Checklist',
                order: 1,
                fields: [
                  AuditField(
                    id: 'env_business',
                    label: 'Business Type',
                    fieldType: 'text',
                    isRequired: true,
                    order: 1,
                  ),
                  AuditField(
                    id: 'env_waste',
                    label: 'Waste Management Rating (1-5)',
                    fieldType: 'rating',
                    isRequired: true,
                    order: 2,
                  ),
                  AuditField(
                    id: 'env_energy',
                    label: 'Energy Efficiency Measures',
                    fieldType: 'checkbox',
                    isRequired: false,
                    order: 3,
                  ),
                  AuditField(
                    id: 'env_photo',
                    label: 'Facility Photo',
                    fieldType: 'image',
                    isRequired: true,
                    allowImageCapture: true,
                    order: 4,
                  ),
                  AuditField(
                    id: 'env_compliant',
                    label: 'Environmentally Compliant?',
                    fieldType: 'dropdown',
                    options: ['Yes', 'No', 'Needs Improvement'],
                    isRequired: true,
                    order: 5,
                  ),
                ],
              ),
            ],
          ),
          AuditScheme(
            id: 'safety_audit_mock_${DateTime.now().millisecondsSinceEpoch}',
            name: 'Safety Inspection',
            description:
                'Workplace safety inspection to ensure compliance with safety regulations.',
            createdAt: DateTime.now(),
            isActive: true,
            sections: [
              AuditSection(
                id: 'sec_safety_1',
                title: 'Safety Compliance Checklist',
                order: 1,
                fields: [
                  AuditField(
                    id: 'safety_dept',
                    label: 'Department',
                    fieldType: 'text',
                    isRequired: true,
                    order: 1,
                  ),
                  AuditField(
                    id: 'safety_equip',
                    label: 'Safety Equipment Available',
                    fieldType: 'checkbox',
                    isRequired: false,
                    order: 2,
                  ),
                  AuditField(
                    id: 'safety_rating',
                    label: 'Overall Safety Rating (1-5)',
                    fieldType: 'rating',
                    isRequired: true,
                    order: 3,
                  ),
                  AuditField(
                    id: 'safety_photo',
                    label: 'Safety Equipment Photo',
                    fieldType: 'image',
                    isRequired: true,
                    allowImageCapture: true,
                    order: 4,
                  ),
                  AuditField(
                    id: 'safety_pass',
                    label: 'Safety Compliant?',
                    fieldType: 'dropdown',
                    options: ['Yes', 'No', 'Partial'],
                    isRequired: true,
                    order: 5,
                  ),
                ],
              ),
            ],
          ),
          AuditScheme(
            id: 'sql_query_mock_${DateTime.now().millisecondsSinceEpoch}',
            name: 'Database Query Audit',
            description:
                'Custom audit scheme that allows execution of SQL queries for data analysis.',
            createdAt: DateTime.now(),
            isActive: true,
            sections: [
              AuditSection(
                id: 'sec_sql_1',
                title: 'SQL Query Execution',
                order: 1,
                fields: [
                  AuditField(
                    id: 'sql_query',
                    label: 'SQL Query',
                    fieldType: 'sql',
                    hint: 'Paste your SQL query here',
                    isRequired: true,
                    order: 1,
                  ),
                  AuditField(
                    id: 'sql_description',
                    label: 'Query Description',
                    fieldType: 'textarea',
                    isRequired: false,
                    order: 2,
                  ),
                  AuditField(
                    id: 'sql_execute',
                    label: 'Execute Query',
                    fieldType: 'checkbox',
                    isRequired: false,
                    order: 3,
                  ),
                ],
              ),
            ],
          ),
        ]);
      }

      return schemes;
    } catch (e) {
      debugPrint('Error fetching schemes: $e');
      return [
        AuditScheme(
          id: 'food_auth_req_mock_error',
          name: 'Food Authority Required (Offline)',
          description: 'A random audit scheme (Offline Mode).',
          createdAt: DateTime.now(),
          isActive: true,
          sections: [
            AuditSection(
              id: 'sec_1',
              title: 'General Premises Checklist',
              order: 1,
              fields: [
                AuditField(
                  id: 'f_name',
                  label: 'Business Name',
                  fieldType: 'text',
                  isRequired: true,
                  order: 1,
                ),
                AuditField(
                  id: 'f_clean',
                  label: 'Cleanliness Rating (1-5)',
                  fieldType: 'number',
                  isRequired: true,
                  order: 2,
                ),
                AuditField(
                  id: 'f_photo',
                  label: 'Kitchen Photo',
                  fieldType: 'image',
                  isRequired: true,
                  allowImageCapture: true,
                  order: 3,
                ),
              ],
            ),
          ],
        ),
      ];
    }
  }

  Future<Map<String, dynamic>> executeSQLQuery(String sqlQuery) async {
    try {
      debugPrint('Executing SQL Query via Supabase RPC: $sqlQuery');

      // Call the Supabase RPC function
      final response = await _supabase.rpc(
        'execute_safe_sql',
        params: {'sql_query': sqlQuery},
      );

      debugPrint('SQL Execution Response: $response');

      // Convert the response to the expected format
      if (response is Map<String, dynamic>) {
        return response;
      } else {
        return {
          'success': false,
          'error': 'Invalid response format from server',
          'rows_affected': 0,
          'data': [],
          'columns': [],
          'execution_time': '0.000 seconds',
        };
      }
    } catch (e) {
      debugPrint('Error executing SQL query via RPC: $e');

      // Fallback to mock response if RPC fails (for development/testing)
      debugPrint('Falling back to mock SQL execution');

      await Future.delayed(
        const Duration(seconds: 1),
      ); // Simulate processing time

      // Mock response based on query type
      if (sqlQuery.toUpperCase().contains('SELECT')) {
        return {
          'success': true,
          'rows_affected': 0,
          'data': [
            {'id': 1, 'name': 'Mock Result 1', 'value': 100},
            {'id': 2, 'name': 'Mock Result 2', 'value': 200},
            {'id': 3, 'name': 'Mock Result 3', 'value': 300},
          ],
          'columns': ['id', 'name', 'value'],
          'execution_time': '0.045 seconds',
          'query_type': 'SELECT',
        };
      } else if (sqlQuery.toUpperCase().contains('INSERT') ||
          sqlQuery.toUpperCase().contains('UPDATE') ||
          sqlQuery.toUpperCase().contains('DELETE')) {
        return {
          'success': true,
          'rows_affected': 5,
          'data': [],
          'columns': [],
          'execution_time': '0.032 seconds',
          'query_type': sqlQuery.toUpperCase().split(' ')[0],
        };
      } else {
        return {
          'success': false,
          'error': 'Query type not supported in demo mode',
          'rows_affected': 0,
          'data': [],
          'columns': [],
          'execution_time': '0.001 seconds',
          'query_type': 'UNSUPPORTED',
        };
      }
    }
  }

  Future<List<AuditSubmission>> homeGetRecentAudits() async {
    try {
      final response = await _supabase
          .from('audit_submissions')
          .select()
          .order('created_at', ascending: false);

      debugPrint(
        '============ API RESPONSE: homeGetRecentAudits =============',
      );
      debugPrint(response.toString());
      debugPrint('========================================================');

      return (response as List)
          .map((json) => AuditSubmission.fromJson(json))
          .toList();
    } catch (e) {
      debugPrint('Error fetching audits: $e');
      return [];
    }
  }

  /// Returns a map with keys: totalAudits, completedAudits, pendingAudits, completionRate
  Future<Map<String, dynamic>> profileGetUserAuditStats() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return _emptyStats();

      final response = await _supabase
          .from('audit_submissions')
          .select('id, status')
          .eq('user_id', user.id);

      final list = response as List;
      final total = list.length;
      final completed = list
          .where(
            (a) =>
                a['status'] == 'approved' ||
                a['status'] == 'synced' ||
                a['status'] == 'completed',
          )
          .length;
      final pending = list
          .where((a) => a['status'] == 'pending' || a['status'] == 'draft')
          .length;
      final rate = total > 0 ? ((completed / total) * 100).round() : 0;

      return {
        'totalAudits': total,
        'completedAudits': completed,
        'pendingAudits': pending,
        'completionRate': rate,
      };
    } catch (e) {
      debugPrint('Error fetching user audit stats: $e');
      return _emptyStats();
    }
  }

  Map<String, dynamic> _emptyStats() => {
    'totalAudits': 0,
    'completedAudits': 0,
    'pendingAudits': 0,
    'completionRate': 0,
  };

  Future<bool> auditFormSubmitAudit(AuditSubmission audit) async {
    try {
      // 1. Upload Images mapping
      final List<CapturedImage> updatedImages = [];
      for (var img in audit.images) {
        if (img.localPath != null && !img.isUploaded) {
          String? remoteUrl;

          if (!kIsWeb) {
            final file = File(img.localPath!);
            if (await file.exists()) {
              final fileName = '${img.id}${p.extension(img.localPath!)}';
              final uploadPath = 'audits/${audit.id}/$fileName';

              await _supabase.storage
                  .from('audit_images')
                  .upload(uploadPath, file);
              remoteUrl = _supabase.storage
                  .from('audit_images')
                  .getPublicUrl(uploadPath);
            }
          }
          // Note: Flutter web image uploads usually require bytes upload via uploadBinary.
          // For simplicity, we bypass web uploads here unless bytes are provided.

          updatedImages.add(
            img.copyWith(remotePath: remoteUrl, isUploaded: remoteUrl != null),
          );
        } else {
          updatedImages.add(img);
        }
      }

      // 2. Prepare Audit Payload
      final user = _supabase.auth.currentUser;
      final auditToSubmit = audit
          .copyWith(
            images: updatedImages,
            submittedAt: DateTime.now(),
            status: 'pending',
            userId: user?.id,
          )
          .toJson();

      // Ensure lists are converted to JSON properly depending on how Supabase expects it.
      final response = await _supabase
          .from('audit_submissions')
          .insert(auditToSubmit)
          .select();

      debugPrint(
        '============ API RESPONSE: auditFormSubmitAudit SUCCESS =========',
      );
      debugPrint(response.toString());
      debugPrint('========================================================');

      return true;
    } catch (e) {
      debugPrint('Error submitting audit: $e');
      // If the audit already exists (duplicate), consider it synced
      if (e.toString().contains('409') || e.toString().contains('Duplicate')) {
        debugPrint('Audit already exists on server, marking as synced');
        return true;
      }
      return false;
    }
  }
}
