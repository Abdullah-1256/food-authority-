import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/audit_models.dart';
import '../models/user_model.dart' as app_user;

class AdminService {
  final _supabase = Supabase.instance.client;

  // Dashboard Statistics
  Future<Map<String, int>> getDashboardStats() async {
    try {
      debugPrint('Fetching dashboard stats...');
      
      final response = await _supabase
          .from('audit_submissions')
          .select('status');

      // Validate response
      if (response == null) {
        debugPrint('⚠️ No response from server');
        return {
          'total': 0,
          'pending': 0,
          'approved': 0,
          'rejected': 0,
          'draft': 0,
        };
      }

      final stats = <String, int>{
        'total': response.length,
        'pending': 0,
        'approved': 0,
        'rejected': 0,
        'draft': 0,
      };

      for (final submission in response) {
        try {
          final status = submission['status']?.toString()?.toLowerCase() ?? 'draft';
          if (stats.containsKey(status)) {
            stats[status] = (stats[status] ?? 0) + 1;
          }
        } catch (e) {
          debugPrint('⚠️ Error processing submission status: $e');
        }
      }

      debugPrint('✅ Dashboard stats: $stats');
      return stats;
    } catch (e) {
      debugPrint('❌ Error fetching dashboard stats: $e');
      debugPrint('❌ Stack trace: ${StackTrace.current}');
      return {
        'total': 0,
        'pending': 0,
        'approved': 0,
        'rejected': 0,
        'draft': 0,
      };
    }
  }

  // Get Pending Submissions
  Future<List<AuditSubmissionWithUser>> getPendingSubmissions() async {
    try {
      debugPrint('🔄 Fetching pending submissions...');
      
      // Fetch all submissions and filter in code
      final allResponse = await _supabase
          .from('audit_submissions')
          .select('*')
          .order('created_at', ascending: false);

      // Validate response
      if (allResponse == null) {
        debugPrint('⚠️ No response from server');
        return [];
      }

      // Filter for pending and draft submissions
      final response = allResponse.where((submission) {
        try {
          final status = submission['status']?.toString()?.toLowerCase() ?? 'draft';
          return status == 'pending' || status == 'draft';
        } catch (e) {
          debugPrint('⚠️ Error processing submission: $e');
          return false;
        }
      }).toList();

      debugPrint('✅ Found ${response.length} pending submissions');
      return response.map((json) => AuditSubmissionWithUser.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ Error fetching pending submissions: $e');
      debugPrint('❌ Stack trace: ${StackTrace.current}');
      return [];
    }
  }

  // Get All Submissions
  Future<List<AuditSubmissionWithUser>> getAllSubmissions() async {
    try {
      debugPrint('Fetching all submissions...');
      
      final response = await _supabase
          .from('audit_submissions')
          .select('*')
          .order('created_at', ascending: false);

      return response.map((json) => AuditSubmissionWithUser.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching all submissions: $e');
      rethrow;
    }
  }

  // Update Submission Status
  Future<bool> updateSubmissionStatus(String submissionId, String status, {String? notes}) async {
    try {
      debugPrint('Updating submission $submissionId to status: $status');
      
      final updateData = {
        'status': status,
        'reviewed_at': DateTime.now().toIso8601String(),
        'reviewed_by': _supabase.auth.currentUser?.id,
      };

      if (notes != null) {
        updateData['notes'] = notes;
      }

      await _supabase
          .from('audit_submissions')
          .update(updateData)
          .eq('id', submissionId);

      debugPrint('Submission status updated successfully');
      return true;
    } catch (e) {
      debugPrint('Error updating submission status: $e');
      return false;
    }
  }

  // Get Audit Schemes
  Future<List<AuditScheme>> getAuditSchemes() async {
    try {
      debugPrint('Fetching audit schemes...');
      
      final response = await _supabase
          .from('audit_schemes')
          .select('*')
          .order('created_at', ascending: false);

      return response.map((json) => AuditScheme.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching audit schemes: $e');
      rethrow;
    }
  }

  // Create New Audit Scheme
  Future<bool> createAuditScheme({
    required String name,
    required String description,
    required List<Map<String, dynamic>> sections,
    String? logoUrl,
    bool isActive = true,
  }) async {
    try {
      debugPrint('Creating audit scheme: $name');
      
      // Generate a unique ID for the scheme
      final schemeId = 'scheme_${DateTime.now().millisecondsSinceEpoch}';
      
      final schemeData = {
        'id': schemeId,
        'name': name.trim(),
        'description': description.trim(),
        'logo_url': logoUrl,
        'is_active': isActive,
        'sections': sections,
        'created_at': DateTime.now().toIso8601String(),
      };

      await _supabase.from('audit_schemes').insert(schemeData);

      debugPrint('Audit scheme created successfully with id: $schemeId');
      return true;
    } catch (e) {
      debugPrint('Error creating audit scheme: $e');
      return false;
    }
  }

  // Update Audit Scheme
  Future<bool> updateAuditScheme(String schemeId, Map<String, dynamic> updates) async {
    try {
      debugPrint('Updating audit scheme: $schemeId');
      
      updates['updated_at'] = DateTime.now().toIso8601String();
      
      await _supabase
          .from('audit_schemes')
          .update(updates)
          .eq('id', schemeId);

      debugPrint('Audit scheme updated successfully');
      return true;
    } catch (e) {
      debugPrint('Error updating audit scheme: $e');
      return false;
    }
  }

  // Delete Audit Scheme
  Future<bool> deleteAuditScheme(String schemeId) async {
    try {
      debugPrint('Deleting audit scheme: $schemeId');
      
      await _supabase
          .from('audit_schemes')
          .delete()
          .eq('id', schemeId);

      debugPrint('Audit scheme deleted successfully');
      return true;
    } catch (e) {
      debugPrint('Error deleting audit scheme: $e');
      return false;
    }
  }

  // Get All Users
  Future<List<app_user.User>> getAllUsers() async {
    try {
      debugPrint('Fetching all users...');
      
      final response = await _supabase
          .from('profiles')
          .select('*')
          .order('created_at', ascending: false);

      return response.map((json) => app_user.User.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching users: $e');
      rethrow;
    }
  }

  // Update User Role
  Future<bool> updateUserRole(String userId, String role, bool isApproved) async {
    try {
      debugPrint('Updating user role: $userId to $role');
      
      await _supabase
          .from('profiles')
          .update({
            'role': role,
            'is_approved': isApproved,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);

      debugPrint('User role updated successfully');
      return true;
    } catch (e) {
      debugPrint('Error updating user role: $e');
      return false;
    }
  }
}

// Extended model for submissions with user email
class AuditSubmissionWithUser extends AuditSubmission {
  final String? userEmail;

  AuditSubmissionWithUser({
    required super.id,
    super.schemeId,
    required super.schemeName,
    super.locationName,
    super.latitude,
    super.longitude,
    required super.fieldValues,
    required super.images,
    required super.status,
    required super.createdAt,
    super.submittedAt,
    super.reviewedAt,
    super.reviewedBy,
    super.notes,
    super.userId,
    this.userEmail,
  });

  factory AuditSubmissionWithUser.fromJson(Map<String, dynamic> json) {
    return AuditSubmissionWithUser(
      id: json['id'] ?? '',
      schemeId: json['scheme_id'],
      schemeName: json['scheme_name'] ?? '',
      locationName: json['location_name'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      fieldValues: json['field_values'] ?? {},
      images: (json['images'] as List<dynamic>?)
          ?.map((e) => CapturedImage.fromJson(e))
          .toList() ?? [],
      status: json['status'] ?? 'draft',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      submittedAt: json['submitted_at'] != null
          ? DateTime.parse(json['submitted_at'])
          : null,
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'])
          : null,
      reviewedBy: json['reviewed_by'],
      notes: json['notes'],
      userId: json['user_id'],
      userEmail: json['profiles']?['email'],
    );
  }
}
