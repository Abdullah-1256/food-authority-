class AppConstants {
  // App Info
  static const String appName = 'SCI In-Sites';
  static const String appTagline = 'Supply Chain Auditing Simplified';
  static const String companyWebsite = 'https://www.scinsites.com';

  // Layout Constants
  static const double maxContentWidth = 1200.0;
  static const double sideNavWidth = 280.0;
  static const double bottomNavHeight = 65.0;

  // Test Credentials (removed for production)

  // Storage Keys
  static const String keyIsLoggedIn = 'is_logged_in';
  static const String keyUserToken = 'user_token';
  static const String keyUserId = 'user_id';
  static const String keyUserName = 'user_name';
  static const String keyUserEmail = 'user_email';
  static const String keyUserPhone = 'user_phone';
  static const String keyUserRole = 'user_role';
  static const String keyLanguageCode = 'language_code';
  static const String keyCustomLogo = 'custom_logo';
  static const String keyCustomScheme = 'custom_scheme';
  static const String keyPendingUploads = 'pending_uploads';

  // API Endpoints (placeholder - will be configured)
  static const String baseUrl = 'https://api.scinsites.com';
  static const String apiVersion = '/api/v1';

  // SMS Auth
  static const int smsCodeLength = 6;
  static const int smsCodeExpiryMinutes = 5;

  // Upload
  static const int maxImageSizeMB = 10;
  static const List<String> allowedImageExtensions = ['jpg', 'jpeg', 'png'];

  // Pagination
  static const int defaultPageSize = 20;

  // Animation Durations
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 400);
  static const Duration longAnimation = Duration(milliseconds: 600);

  // Supported Languages
  static const List<Map<String, String>> supportedLanguages = [
    {'code': 'en', 'name': 'English', 'nativeName': 'English'},
    {'code': 'es', 'name': 'Spanish', 'nativeName': 'Español'},
    {'code': 'fr', 'name': 'French', 'nativeName': 'Français'},
    {'code': 'de', 'name': 'German', 'nativeName': 'Deutsch'},
    {'code': 'it', 'name': 'Italian', 'nativeName': 'Italiano'},
    {'code': 'pt', 'name': 'Portuguese', 'nativeName': 'Português'},
    {'code': 'ar', 'name': 'Arabic', 'nativeName': 'العربية'},
    {'code': 'zh', 'name': 'Chinese', 'nativeName': '中文'},
    {'code': 'ja', 'name': 'Japanese', 'nativeName': '日本語'},
    {'code': 'hi', 'name': 'Hindi', 'nativeName': 'हिन्दी'},
  ];

  // Field Types for Customizable Forms
  static const List<String> fieldTypes = [
    'text', // Simple text input
    'textarea', // Multi-line text
    'number', // Numeric input
    'dropdown', // Dropdown selection
    'checkbox', // Yes/No or multiple choice
    'radio', // Single choice from options
    'date', // Date picker
    'time', // Time picker
    'datetime', // Date and time
    'image', // Image capture
    'signature', // Digital signature
    'location', // GPS location capture
    'rating', // Star rating (1-5)
    'slider', // Range slider
    'file', // File attachment
  ];

  // Audit Status
  static const List<String> auditStatuses = [
    'draft', // Not yet submitted
    'pending', // Awaiting approval
    'approved', // Approved by admin
    'rejected', // Rejected by admin
    'archived', // Archived
  ];
}
