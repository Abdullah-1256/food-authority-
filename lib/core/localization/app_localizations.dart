import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      // General
      'app_name': 'SCI In-Sites',
      'tagline': 'Supply Chain Auditing Simplified',

      // Navigation
      'nav_home': 'Home',
      'nav_audits': 'Audits',
      'nav_profile': 'Account',
      'nav_settings': 'Settings',

      // Auth
      'login': 'Login',
      'logout': 'Logout',
      'sign_up': 'Sign Up',
      'phone_number': 'Phone Number',
      'verify_code': 'Verify Code',
      'send_code': 'Send Code',
      'resend_code': 'Resend Code',
      'enter_phone': 'Enter your phone number',
      'enter_code': 'Enter the verification code',
      'code_sent': 'Code sent to',
      'didnt_receive': "Didn't receive the code?",
      'full_name': 'Full Name',
      'email': 'Email',
      'confirm_password': 'Confirm Password',
      'password': 'Password',
      'forgot_password': 'Forgot Password?',
      'create_account': 'Create Account',
      'already_have_account': 'Already have an account?',
      'dont_have_account': "Don't have an account?",
      'approval_pending': 'Your account is pending approval',
      'approval_message': 'Please wait for admin approval to access the app.',

      // Home
      'welcome_back': 'Welcome back',
      'start_audit': 'Start New Audit',
      'recent_audits': 'Recent Audits',
      'pending_uploads': 'Pending Uploads',
      'total_audits': 'Total Audits',
      'completed_audits': 'Completed',
      'draft_audits': 'Drafts',
      'no_audits': 'No audits yet',
      'view_all': 'View All',

      // Audit
      'new_audit': 'New Audit',
      'select_scheme': 'Select Scheme',
      'audit_details': 'Audit Details',
      'take_photo': 'Take Photo',
      'add_image': 'Add Image',
      'capture_location': 'Capture Location',
      'submit_audit': 'Submit Audit',
      'save_draft': 'Save Draft',
      'audit_submitted': 'Audit Submitted Successfully',
      'audit_saved': 'Audit Saved as Draft',
      'required_field': 'This field is required',
      'optional': 'Optional',
      'add_notes': 'Add Notes',
      'additional_comments': 'Additional Comments',

      // Location
      'location_captured': 'Location Captured',
      'location_permission': 'Location Permission Required',
      'location_message':
          'Please enable location services to capture audit location.',
      'enable_location': 'Enable Location',
      'current_location': 'Current Location',

      // Camera
      'camera_permission': 'Camera Permission Required',
      'camera_message': 'Please enable camera access to take photos.',
      'enable_camera': 'Enable Camera',
      'retake_photo': 'Retake Photo',
      'use_photo': 'Use Photo',
      'photo_captured': 'Photo Captured',

      // Settings
      'language': 'Language',
      'select_language': 'Select Language',
      'notifications': 'Notifications',
      'enable_notifications': 'Enable Notifications',
      'dark_mode': 'Dark Mode',
      'offline_mode': 'Offline Mode',
      'clear_cache': 'Clear Cache',
      'about': 'About',
      'version': 'Version',
      'privacy_policy': 'Privacy Policy',
      'terms_of_service': 'Terms of Service',
      'contact_support': 'Contact Support',

      // Profile
      'edit_profile': 'Edit Profile',
      'my_audits': 'My Audits',
      'my_uploads': 'My Uploads',
      'change_photo': 'Change Photo',
      'member_since': 'Member Since',

      // Status
      'draft': 'Draft',
      'pending': 'Pending',
      'approved': 'Approved',
      'rejected': 'Rejected',
      'completed': 'Completed',

      // Errors
      'error': 'Error',
      'error_occurred': 'An error occurred',
      'try_again': 'Try Again',
      'no_internet': 'No Internet Connection',
      'offline_message':
          'You are currently offline. Data will be synced when connected.',
      'something_went_wrong': 'Something went wrong',

      // Success
      'success': 'Success',
      'operation_success': 'Operation completed successfully',

      // Confirmation
      'confirm': 'Confirm',
      'cancel': 'Cancel',
      'yes': 'Yes',
      'no': 'No',
      'delete': 'Delete',
      'edit': 'Edit',
      'save': 'Save',
      'submit': 'Submit',
      'confirm_delete': 'Are you sure you want to delete?',
      'confirm_submit': 'Are you sure you want to submit?',
    },
    'es': {
      'app_name': 'SCI In-Sites',
      'tagline': 'Auditoría de Cadena de Suministro Simplificada',
      'nav_home': 'Inicio',
      'nav_audits': 'Auditorías',
      'nav_profile': 'Cuenta',
      'nav_settings': 'Ajustes',
      'login': 'Iniciar Sesión',
      'logout': 'Cerrar Sesión',
      'sign_up': 'Registrarse',
      'phone_number': 'Número de Teléfono',
      'verify_code': 'Verificar Código',
      'send_code': 'Enviar Código',
      'resend_code': 'Reenviar Código',
      'enter_phone': 'Ingrese su número de teléfono',
      'enter_code': 'Ingrese el código de verificación',
      'code_sent': 'Código enviado a',
      'didnt_receive': '¿No recibió el código?',
      'full_name': 'Nombre Completo',
      'email': 'Correo Electrónico',
      'confirm_password': 'Confirmar Contraseña',
      'password': 'Contraseña',
      'forgot_password': '¿Olvidó su contraseña?',
      'create_account': 'Crear Cuenta',
      'already_have_account': '¿Ya tiene una cuenta?',
      'dont_have_account': '¿No tiene una cuenta?',
      'approval_pending': 'Su cuenta está pendiente de aprobación',
      'approval_message':
          'Espere la aprobación del administrador para acceder a la aplicación.',
      'welcome_back': 'Bienvenido',
      'start_audit': 'Iniciar Nueva Auditoría',
      'recent_audits': 'Auditorías Recientes',
      'pending_uploads': 'Cargas Pendientes',
      'total_audits': 'Total de Auditorías',
      'completed_audits': 'Completadas',
      'draft_audits': 'Borradores',
      'no_audits': 'Sin auditorías aún',
      'view_all': 'Ver Todo',
      'new_audit': 'Nueva Auditoría',
      'select_scheme': 'Seleccionar Esquema',
      'audit_details': 'Detalles de Auditoría',
      'take_photo': 'Tomar Foto',
      'add_image': 'Agregar Imagen',
      'capture_location': 'Capturar Ubicación',
      'submit_audit': 'Enviar Auditoría',
      'save_draft': 'Guardar Borrador',
      'audit_submitted': 'Auditoría Enviada Exitosamente',
      'audit_saved': 'Auditoría Guardada como Borrador',
      'required_field': 'Este campo es obligatorio',
      'optional': 'Opcional',
      'add_notes': 'Agregar Notas',
      'additional_comments': 'Comentarios Adicionales',
      'location_captured': 'Ubicación Capturada',
      'location_permission': 'Permiso de Ubicación Requerido',
      'location_message': 'Por favor habilite los servicios de ubicación.',
      'enable_location': 'Habilitar Ubicación',
      'current_location': 'Ubicación Actual',
      'camera_permission': 'Permiso de Cámara Requerido',
      'camera_message': 'Por favor habilite el acceso a la cámara.',
      'enable_camera': 'Habilitar Cámara',
      'retake_photo': 'Retomar Foto',
      'use_photo': 'Usar Foto',
      'photo_captured': 'Foto Capturada',
      'language': 'Idioma',
      'select_language': 'Seleccionar Idioma',
      'notifications': 'Notificaciones',
      'enable_notifications': 'Habilitar Notificaciones',
      'dark_mode': 'Modo Oscuro',
      'offline_mode': 'Modo Sin Conexión',
      'clear_cache': 'Limpiar Caché',
      'about': 'Acerca de',
      'version': 'Versión',
      'privacy_policy': 'Política de Privacidad',
      'terms_of_service': 'Términos de Servicio',
      'contact_support': 'Contactar Soporte',
      'edit_profile': 'Editar Perfil',
      'my_audits': 'Mis Auditorías',
      'my_uploads': 'Mis Cargas',
      'change_photo': 'Cambiar Foto',
      'member_since': 'Miembro Desde',
      'draft': 'Borrador',
      'pending': 'Pendiente',
      'approved': 'Aprobado',
      'rejected': 'Rechazado',
      'completed': 'Completado',
      'error': 'Error',
      'error_occurred': 'Ocurrió un error',
      'try_again': 'Intentar de Nuevo',
      'no_internet': 'Sin Conexión a Internet',
      'offline_message':
          'Está sin conexión. Los datos se sincronizarán cuando se conecte.',
      'something_went_wrong': 'Algo salió mal',
      'success': 'Éxito',
      'operation_success': 'Operación completada exitosamente',
      'confirm': 'Confirmar',
      'cancel': 'Cancelar',
      'yes': 'Sí',
      'no': 'No',
      'delete': 'Eliminar',
      'edit': 'Editar',
      'save': 'Guardar',
      'submit': 'Enviar',
      'confirm_delete': '¿Está seguro de que desea eliminar?',
      'confirm_submit': '¿Está seguro de que desea enviar?',
    },
    'fr': {
      'app_name': 'SCI In-Sites',
      'tagline': 'Audit de Chaîne d\'Approvisionnement Simplifié',
      'nav_home': 'Accueil',
      'nav_audits': 'Audits',
      'nav_profile': 'Compte',
      'nav_settings': 'Paramètres',
      'login': 'Connexion',
      'logout': 'Déconnexion',
      'sign_up': 'S\'inscrire',
      'phone_number': 'Numéro de Téléphone',
      'verify_code': 'Vérifier le Code',
      'send_code': 'Envoyer le Code',
      'resend_code': 'Renvoyer le Code',
      'enter_phone': 'Entrez votre numéro de téléphone',
      'enter_code': 'Entrez le code de vérification',
      'code_sent': 'Code envoyé à',
      'didnt_receive': 'Vous n\'avez pas reçu le code?',
      'full_name': 'Nom Complet',
      'email': 'E-mail',
      'confirm_password': 'Confirmer le Mot de Passe',
      'password': 'Mot de Passe',
      'forgot_password': 'Mot de passe oublié?',
      'create_account': 'Créer un Compte',
      'already_have_account': 'Déjà un compte?',
      'dont_have_account': 'Pas de compte?',
      'approval_pending': 'Votre compte est en attente d\'approbation',
      'approval_message':
          'Veuillez attendre l\'approbation de l\'administrateur.',
      'welcome_back': 'Bienvenue',
      'start_audit': 'Commencer un Nouvel Audit',
      'recent_audits': 'Audits Récents',
      'pending_uploads': 'Téléchargements en Attente',
      'total_audits': 'Total des Audits',
      'completed_audits': 'Terminés',
      'draft_audits': 'Brouillons',
      'no_audits': 'Pas encore d\'audits',
      'view_all': 'Voir Tout',
      'new_audit': 'Nouvel Audit',
      'select_scheme': 'Sélectionner le Schéma',
      'audit_details': 'Détails de l\'Audit',
      'take_photo': 'Prendre une Photo',
      'add_image': 'Ajouter une Image',
      'capture_location': 'Capturer la Position',
      'submit_audit': 'Soumettre l\'Audit',
      'save_draft': 'Enregistrer le Brouillon',
      'audit_submitted': 'Audit Soumis avec Succès',
      'audit_saved': 'Audit Enregistré comme Brouillon',
      'required_field': 'Ce champ est obligatoire',
      'optional': 'Facultatif',
      'add_notes': 'Ajouter des Notes',
      'additional_comments': 'Commentaires Supplémentaires',
      'location_captured': 'Position Capturée',
      'location_permission': 'Autorisation de Position Requise',
      'location_message': 'Veuillez activer les services de localisation.',
      'enable_location': 'Activer la Localisation',
      'current_location': 'Position Actuelle',
      'camera_permission': 'Autorisation de Caméra Requise',
      'camera_message': 'Veuillez activer l\'accès à la caméra.',
      'enable_camera': 'Activer la Caméra',
      'retake_photo': 'Reprendre la Photo',
      'use_photo': 'Utiliser la Photo',
      'photo_captured': 'Photo Capturée',
      'language': 'Langue',
      'select_language': 'Sélectionner la Langue',
      'notifications': 'Notifications',
      'enable_notifications': 'Activer les Notifications',
      'dark_mode': 'Mode Sombre',
      'offline_mode': 'Mode Hors Ligne',
      'clear_cache': 'Vider le Cache',
      'about': 'À Propos',
      'version': 'Version',
      'privacy_policy': 'Politique de Confidentialité',
      'terms_of_service': 'Conditions d\'Utilisation',
      'contact_support': 'Contacter le Support',
      'edit_profile': 'Modifier le Profil',
      'my_audits': 'Mes Audits',
      'my_uploads': 'Mes Téléchargements',
      'change_photo': 'Changer la Photo',
      'member_since': 'Membre Depuis',
      'draft': 'Brouillon',
      'pending': 'En Attente',
      'approved': 'Approuvé',
      'rejected': 'Rejeté',
      'completed': 'Terminé',
      'error': 'Erreur',
      'error_occurred': 'Une erreur s\'est produite',
      'try_again': 'Réessayer',
      'no_internet': 'Pas de Connexion Internet',
      'offline_message':
          'Vous êtes hors ligne. Les données seront synchronisées une fois connecté.',
      'something_went_wrong': 'Quelque chose s\'est mal passé',
      'success': 'Succès',
      'operation_success': 'Opération terminée avec succès',
      'confirm': 'Confirmer',
      'cancel': 'Annuler',
      'yes': 'Oui',
      'no': 'Non',
      'delete': 'Supprimer',
      'edit': 'Modifier',
      'save': 'Enregistrer',
      'submit': 'Soumettre',
      'confirm_delete': 'Êtes-vous sûr de vouloir supprimer?',
      'confirm_submit': 'Êtes-vous sûr de vouloir soumettre?',
    },
    // Add more languages as needed
  };

  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ??
        _localizedValues['en']?[key] ??
        key;
  }

  // Helper getters for common translations
  String get appName => translate('app_name');
  String get tagline => translate('tagline');
  String get login => translate('login');
  String get logout => translate('logout');
  String get signUp => translate('sign_up');
  String get phoneNumber => translate('phone_number');
  String get verifyCode => translate('verify_code');
  String get sendCode => translate('send_code');
  String get resendCode => translate('resend_code');
  String get enterPhone => translate('enter_phone');
  String get enterCode => translate('enter_code');
  String get codeSent => translate('code_sent');
  String get didntReceive => translate('didnt_receive');
  String get fullName => translate('full_name');
  String get email => translate('email');
  String get password => translate('password');
  String get confirmPassword => translate('confirm_password');
  String get forgotPassword => translate('forgot_password');
  String get createAccount => translate('create_account');
  String get alreadyHaveAccount => translate('already_have_account');
  String get dontHaveAccount => translate('dont_have_account');
  String get approvalPending => translate('approval_pending');
  String get approvalMessage => translate('approval_message');
  String get welcomeBack => translate('welcome_back');
  String get startAudit => translate('start_audit');
  String get recentAudits => translate('recent_audits');
  String get pendingUploads => translate('pending_uploads');
  String get totalAudits => translate('total_audits');
  String get completedAudits => translate('completed_audits');
  String get draftAudits => translate('draft_audits');
  String get noAudits => translate('no_audits');
  String get viewAll => translate('view_all');
  String get newAudit => translate('new_audit');
  String get selectScheme => translate('select_scheme');
  String get auditDetails => translate('audit_details');
  String get takePhoto => translate('take_photo');
  String get addImage => translate('add_image');
  String get captureLocation => translate('capture_location');
  String get submitAudit => translate('submit_audit');
  String get saveDraft => translate('save_draft');
  String get auditSubmitted => translate('audit_submitted');
  String get auditSaved => translate('audit_saved');
  String get requiredField => translate('required_field');
  String get optional => translate('optional');
  String get addNotes => translate('add_notes');
  String get additionalComments => translate('additional_comments');
  String get locationCaptured => translate('location_captured');
  String get locationPermission => translate('location_permission');
  String get locationMessage => translate('location_message');
  String get enableLocation => translate('enable_location');
  String get currentLocation => translate('current_location');
  String get cameraPermission => translate('camera_permission');
  String get cameraMessage => translate('camera_message');
  String get enableCamera => translate('enable_camera');
  String get retakePhoto => translate('retake_photo');
  String get usePhoto => translate('use_photo');
  String get photoCaptured => translate('photo_captured');
  String get language => translate('language');
  String get selectLanguage => translate('select_language');
  String get notifications => translate('notifications');
  String get enableNotifications => translate('enable_notifications');
  String get darkMode => translate('dark_mode');
  String get offlineMode => translate('offline_mode');
  String get clearCache => translate('clear_cache');
  String get about => translate('about');
  String get version => translate('version');
  String get privacyPolicy => translate('privacy_policy');
  String get termsOfService => translate('terms_of_service');
  String get contactSupport => translate('contact_support');
  String get editProfile => translate('edit_profile');
  String get myAudits => translate('my_audits');
  String get myUploads => translate('my_uploads');
  String get changePhoto => translate('change_photo');
  String get memberSince => translate('member_since');
  String get draft => translate('draft');
  String get pending => translate('pending');
  String get approved => translate('approved');
  String get rejected => translate('rejected');
  String get completed => translate('completed');
  String get error => translate('error');
  String get errorOccurred => translate('error_occurred');
  String get tryAgain => translate('try_again');
  String get noInternet => translate('no_internet');
  String get offlineMessage => translate('offline_message');
  String get somethingWentWrong => translate('something_went_wrong');
  String get success => translate('success');
  String get operationSuccess => translate('operation_success');
  String get confirm => translate('confirm');
  String get cancel => translate('cancel');
  String get yes => translate('yes');
  String get no => translate('no');
  String get delete => translate('delete');
  String get edit => translate('edit');
  String get save => translate('save');
  String get submit => translate('submit');
  String get confirmDelete => translate('confirm_delete');
  String get confirmSubmit => translate('confirm_submit');
  String get navHome => translate('nav_home');
  String get navAudits => translate('nav_audits');
  String get navProfile => translate('nav_profile');
  String get navSettings => translate('nav_settings');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return [
      'en',
      'es',
      'fr',
      'de',
      'it',
      'pt',
      'ar',
      'zh',
      'ja',
      'hi',
    ].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
