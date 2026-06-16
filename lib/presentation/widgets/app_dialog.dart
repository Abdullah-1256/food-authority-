import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';

enum AppDialogType { error, success, warning, info }

/// A beautiful card-style alert dialog matching modern UI patterns.
/// Shows a colored header with icon, title, message, and action button.
class AppDialog extends StatelessWidget {
  final AppDialogType type;
  final String title;
  final String message;
  final String buttonText;
  final VoidCallback? onButtonPressed;

  const AppDialog({
    super.key,
    required this.type,
    required this.title,
    required this.message,
    required this.buttonText,
    this.onButtonPressed,
  });

  Color get _headerColor {
    switch (type) {
      case AppDialogType.error:
        return const Color(0xFFEF5350);
      case AppDialogType.success:
        return const Color(0xFF66BB6A);
      case AppDialogType.warning:
        return const Color(0xFFFFA726);
      case AppDialogType.info:
        return AppColors.info;
    }
  }

  Color get _buttonColor {
    switch (type) {
      case AppDialogType.error:
        return const Color(0xFFEF5350);
      case AppDialogType.success:
        return const Color(0xFF66BB6A);
      case AppDialogType.warning:
        return const Color(0xFFFFA726);
      case AppDialogType.info:
        return AppColors.info;
    }
  }

  IconData get _icon {
    switch (type) {
      case AppDialogType.error:
        return Icons.warning_rounded;
      case AppDialogType.success:
        return Icons.check_circle_outline_rounded;
      case AppDialogType.warning:
        return Icons.error_outline_rounded;
      case AppDialogType.info:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 16,
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 340),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Colored Header with Icon
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32),
              decoration: BoxDecoration(
                color: _headerColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(_icon, color: Colors.white, size: 48),
                  ),
                ],
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              child: Column(
                children: [
                  // Title
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Message
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            // Action Button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: onButtonPressed ?? () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _buttonColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: Text(
                    buttonText,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Static Helper Methods ────────────────────────────────────────

  /// Show an error dialog with a user-friendly message parsed from the exception.
  static Future<void> showError(
    BuildContext context, {
    required dynamic error,
    String? title,
    String? buttonText,
    VoidCallback? onButtonPressed,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AppDialog(
        type: AppDialogType.error,
        title: title ?? 'Error!',
        message: parseErrorMessage(error),
        buttonText: buttonText ?? 'Try Again',
        onButtonPressed: onButtonPressed ?? () => Navigator.pop(ctx),
      ),
    );
  }

  /// Show a success dialog.
  static Future<void> showSuccess(
    BuildContext context, {
    required String title,
    required String message,
    String? buttonText,
    VoidCallback? onButtonPressed,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AppDialog(
        type: AppDialogType.success,
        title: title,
        message: message,
        buttonText: buttonText ?? 'Close',
        onButtonPressed: onButtonPressed ?? () => Navigator.pop(ctx),
      ),
    );
  }

  /// Show a warning dialog.
  static Future<void> showWarning(
    BuildContext context, {
    required String title,
    required String message,
    String? buttonText,
    VoidCallback? onButtonPressed,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AppDialog(
        type: AppDialogType.warning,
        title: title,
        message: message,
        buttonText: buttonText ?? 'OK',
        onButtonPressed: onButtonPressed ?? () => Navigator.pop(ctx),
      ),
    );
  }

  /// Parses various types of exceptions/errors into user-friendly messages.
  static String parseErrorMessage(dynamic error) {
    final raw = error.toString();

    // Supabase AuthException
    if (error is AuthException) {
      return _friendlyAuthMessage(error.message, error.statusCode);
    }

    // PostgrestException (database errors)
    if (error is PostgrestException) {
      return _friendlyDatabaseMessage(error.message, error.code);
    }

    // StorageException
    if (error is StorageException) {
      return 'File upload failed. Please check your file and try again.';
    }

    // Generic Exception with message
    if (error is Exception) {
      final msg = raw.replaceFirst('Exception: ', '');
      return _cleanMessage(msg);
    }

    // Socket / Network errors
    if (raw.contains('SocketException') || raw.contains('HandshakeException')) {
      return 'Unable to connect to the server. Please check your internet connection and try again.';
    }

    if (raw.contains('TimeoutException')) {
      return 'The request timed out. Please check your connection and try again.';
    }

    if (raw.contains('FormatException')) {
      return 'Invalid data received from the server. Please try again later.';
    }

    return _cleanMessage(raw);
  }

  /// Maps Supabase auth error messages to user-friendly text.
  static String _friendlyAuthMessage(String message, String? statusCode) {
    final lowerMsg = message.toLowerCase();

    if (lowerMsg.contains('invalid login credentials') ||
        lowerMsg.contains('invalid_credentials')) {
      return 'The email or password you entered is incorrect. Please try again.';
    }
    if (lowerMsg.contains('email not confirmed')) {
      return 'Your email address has not been verified. Please check your inbox for a confirmation link.';
    }
    if (lowerMsg.contains('user already registered') ||
        lowerMsg.contains('already exists')) {
      return 'An account with this email or phone number already exists. Try logging in instead.';
    }
    if (lowerMsg.contains('invalid otp') || lowerMsg.contains('token')) {
      return 'The verification code is invalid or has expired. Please request a new code.';
    }
    if (lowerMsg.contains('rate limit') || lowerMsg.contains('too many')) {
      return 'Too many attempts. Please wait a few minutes before trying again.';
    }
    if (lowerMsg.contains('password') && lowerMsg.contains('weak')) {
      return 'Your password is too weak. Please use at least 6 characters with a mix of letters and numbers.';
    }
    if (lowerMsg.contains('session') || lowerMsg.contains('expired')) {
      return 'Your session has expired. Please log in again.';
    }
    if (lowerMsg.contains('phone') && lowerMsg.contains('invalid')) {
      return 'The phone number format is invalid. Please include your country code (e.g., +1234567890).';
    }
    if (lowerMsg.contains('email') && lowerMsg.contains('invalid')) {
      return 'Please enter a valid email address.';
    }
    if (lowerMsg.contains('not allowed') || lowerMsg.contains('forbidden')) {
      return 'You do not have permission to perform this action.';
    }
    if (lowerMsg.contains('network') || lowerMsg.contains('connection')) {
      return 'Unable to connect to the server. Please check your internet connection.';
    }

    // Fallback: clean up the raw message
    return _cleanMessage(message);
  }

  /// Maps Supabase database/Postgrest error codes to user-friendly text.
  static String _friendlyDatabaseMessage(String message, String? code) {
    switch (code) {
      case '23505': // unique_violation
        return 'This record already exists. Please check your data and try again.';
      case '23503': // foreign_key_violation
        return 'This operation references data that does not exist.';
      case '23502': // not_null_violation
        return 'Some required fields are missing. Please fill in all required fields.';
      case '42501': // insufficient_privilege
        return 'You do not have permission to perform this action.';
      case '42P01': // undefined_table
        return 'A system configuration error occurred. Please contact support.';
      case 'PGRST301': // no rows
        return 'The requested record was not found.';
      default:
        return _cleanMessage(message);
    }
  }

  /// Cleans up raw messages for display.
  static String _cleanMessage(String message) {
    // Remove common exception prefixes
    var clean = message
        .replaceAll(
          RegExp(
            r'^(Exception|Error|AuthException|PostgrestException|StorageException):\s*',
          ),
          '',
        )
        .replaceAll(RegExp(r'\{.*\}'), '') // Remove JSON blobs
        .replaceAll(RegExp(r'^\[.*?\]\s*'), '') // Remove bracketed prefixes
        .trim();

    // Capitalize first letter
    if (clean.isNotEmpty) {
      clean = clean[0].toUpperCase() + clean.substring(1);
    }

    // Ensure it ends with a period
    if (clean.isNotEmpty &&
        !clean.endsWith('.') &&
        !clean.endsWith('!') &&
        !clean.endsWith('?')) {
      clean = '$clean.';
    }

    // Fallback if nothing left
    if (clean.isEmpty || clean == '.') {
      return 'Something went wrong. Please try again later.';
    }

    return clean;
  }
}
