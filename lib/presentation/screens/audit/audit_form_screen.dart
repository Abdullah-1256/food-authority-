import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../data/models/audit_models.dart';
import '../../../data/remote/api_service.dart';
import '../../../data/local/database_helper.dart';
import '../../../data/local/local_data_source.dart';

import '../../widgets/app_dialog.dart';
import '../../widgets/common_widgets.dart';

class AuditFormScreen extends StatefulWidget {
  final AuditScheme? scheme;

  const AuditFormScreen({super.key, this.scheme});

  @override
  State<AuditFormScreen> createState() => _AuditFormScreenState();
}

class _AuditFormScreenState extends State<AuditFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _fieldValues = {};
  final List<CapturedImage> _capturedImages = [];
  LocationData? _locationData;
  bool _isLoading = false;
  bool _isOnline = true;
  int _currentSectionIndex = 0;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // Sample customizable fields for demonstration
  late List<AuditSection> _sections;

  @override
  void initState() {
    super.initState();
    _sections = widget.scheme?.sections ?? _getDefaultSections();
    if (_sections.isEmpty) {
      _sections = _getDefaultSections();
    }
    _initializeFields();
    _requestPermissions();
    _initConnectivityListener();
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  void _initConnectivityListener() {
    Connectivity().checkConnectivity().then((results) {
      _handleConnectivityChange(results);
    });

    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      _handleConnectivityChange(results);
    });
  }

  void _handleConnectivityChange(List<ConnectivityResult> results) {
    final hasConnection = results.any((r) => r != ConnectivityResult.none);
    if (mounted) {
      setState(() {
        _isOnline = hasConnection;
      });
    }
  }

  Future<void> _requestPermissions() async {
    // Proactively ask the user for location and camera permissions
    final locationStatus = await Permission.location.status;
    if (!locationStatus.isGranted) {
      await Permission.location.request();
    }

    final cameraStatus = await Permission.camera.status;
    if (!cameraStatus.isGranted) {
      await Permission.camera.request();
    }
  }

  List<AuditSection> _getDefaultSections() {
    return [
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
    ];
  }

  void _initializeFields() {
    for (var section in _sections) {
      for (var field in section.fields) {
        _fieldValues[field.id] = field.defaultValue ?? '';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final schemeName = widget.scheme?.name ?? 'New Audit';

    return Scaffold(
      appBar: AppBar(
        title: Text(schemeName),
        backgroundColor: AppColors.primaryColor,
        actions: [
          // Location indicator
          if (_locationData != null)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_on,
                    size: 16,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    l10n?.locationCaptured ?? 'Captured',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            // Progress indicator
            if (_sections.isNotEmpty) _buildProgressIndicator(l10n),

            // Form content
            Expanded(
              child: _sections.isEmpty
                  ? EmptyState(
                      icon: Icons.assignment_outlined,
                      title: 'No fields configured',
                      subtitle: 'Contact admin to configure audit fields',
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Section header
                          _buildSectionHeader(_sections[_currentSectionIndex]),
                          const SizedBox(height: 20),

                          // Section fields
                          ..._buildSectionFields(
                            _sections[_currentSectionIndex],
                          ),

                          const SizedBox(height: 32),

                          // Location capture button
                          _buildLocationButton(l10n),

                          const SizedBox(height: 24),

                          // Captured images
                          if (_capturedImages.isNotEmpty)
                            _buildCapturedImages(l10n),
                        ],
                      ),
                    ),
            ),

            // Connectivity status indicator
            if (_sections.isNotEmpty) _buildConnectivityIndicator(),

            const SizedBox(height: 8),

            // Bottom action buttons
            if (_sections.isNotEmpty) _buildBottomActions(l10n),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicator(AppLocalizations? l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Section ${_currentSectionIndex + 1} of ${_sections.length}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${((_currentSectionIndex + 1) / _sections.length * 100).round()}%',
                style: const TextStyle(
                  color: AppColors.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (_currentSectionIndex + 1) / _sections.length,
              backgroundColor: AppColors.dividerColor,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primaryColor,
              ),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(AuditSection section) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryColor, AppColors.primaryLight],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.assignment, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (section.description != null)
                      Text(
                        section.description!,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSectionFields(AuditSection section) {
    return section.fields.map((field) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: _buildFieldWidget(field),
      );
    }).toList();
  }

  Widget _buildFieldWidget(AuditField field) {
    switch (field.fieldType) {
      case 'text':
        return CustomTextField(
          label: field.label + (field.isRequired ? ' *' : ''),
          hint: field.hint,
          controller: TextEditingController(text: _fieldValues[field.id] ?? ''),
          onChanged: (value) => _fieldValues[field.id] = value,
          validator: field.isRequired
              ? (value) {
                  if (value == null || value.isEmpty) {
                    return 'This field is required';
                  }
                  return null;
                }
              : null,
        );

      case 'textarea':
        return CustomTextField(
          label: field.label + (field.isRequired ? ' *' : ''),
          hint: field.hint,
          controller: TextEditingController(text: _fieldValues[field.id] ?? ''),
          onChanged: (value) => _fieldValues[field.id] = value,
          maxLines: 4,
          validator: field.isRequired
              ? (value) {
                  if (value == null || value.isEmpty) {
                    return 'This field is required';
                  }
                  return null;
                }
              : null,
        );

      case 'sql':
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                field.label + (field.isRequired ? ' *' : ''),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              if (field.hint != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: Text(
                    field.hint!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              TextFormField(
                controller: TextEditingController(
                  text: _fieldValues[field.id] ?? '',
                ),
                onChanged: (value) => _fieldValues[field.id] = value,
                maxLines: 8,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 14,
                  color: Colors.blueGrey,
                ),
                decoration: InputDecoration(
                  hintText: 'SELECT * FROM table_name;',
                  hintStyle: TextStyle(
                    fontFamily: 'monospace',
                    color: AppColors.textHint,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: AppColors.dividerColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: AppColors.dividerColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.primaryColor),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: field.isRequired
                    ? (value) {
                        if (value == null || value.isEmpty) {
                          return 'This field is required';
                        }
                        return null;
                      }
                    : null,
              ),
            ],
          ),
        );

      case 'number':
        return CustomTextField(
          label: field.label + (field.isRequired ? ' *' : ''),
          hint: field.hint,
          controller: TextEditingController(text: _fieldValues[field.id] ?? ''),
          keyboardType: TextInputType.number,
          onChanged: (value) => _fieldValues[field.id] = value,
          validator: field.isRequired
              ? (value) {
                  if (value == null || value.isEmpty) {
                    return 'This field is required';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                }
              : null,
        );

      case 'dropdown':
        final currentValue = _fieldValues[field.id]?.toString();
        final isValidOption =
            currentValue != null &&
            (field.options ?? []).contains(currentValue);

        return CustomDropdown<String>(
          label: field.label + (field.isRequired ? ' *' : ''),
          value: isValidOption ? currentValue : null,
          hint: field.hint ?? 'Select option',
          items: (field.options ?? []).map((option) {
            return DropdownMenuItem(value: option, child: Text(option));
          }).toList(),
          onChanged: (value) {
            setState(() {
              _fieldValues[field.id] = value;
            });
          },
          validator: field.isRequired
              ? (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select an option';
                  }
                  return null;
                }
              : null,
        );

      case 'checkbox':
        return _buildCheckboxField(field);

      case 'rating':
        return _buildRatingField(field);

      case 'image':
        return _buildImageField(field);

      default:
        return CustomTextField(
          label: field.label + (field.isRequired ? ' *' : ''),
          hint: field.hint,
          controller: TextEditingController(text: _fieldValues[field.id] ?? ''),
          onChanged: (value) => _fieldValues[field.id] = value,
        );
    }
  }

  Widget _buildCheckboxField(AuditField field) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.dividerColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              field.label + (field.isRequired ? ' *' : ''),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          Switch(
            value: _fieldValues[field.id] == true,
            onChanged: (value) {
              setState(() {
                _fieldValues[field.id] = value;
              });
            },
            activeThumbColor: AppColors.primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildRatingField(AuditField field) {
    final value = _fieldValues[field.id];
    final rating = (value is num)
        ? value.toInt()
        : (int.tryParse(value?.toString() ?? '') ?? 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          field.label + (field.isRequired ? ' *' : ''),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (index) {
            final starValue = index + 1;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _fieldValues[field.id] = starValue;
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  starValue <= rating ? Icons.star : Icons.star_border,
                  size: 48,
                  color: starValue <= rating
                      ? AppColors.secondaryColor
                      : AppColors.textHint,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildImageField(AuditField field) {
    final images = _capturedImages
        .where((img) => img.fieldId == field.id)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          field.label + (field.isRequired ? ' *' : ''),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        if (field.hint != null)
          Text(
            field.hint!,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        const SizedBox(height: 12),

        if (images.isNotEmpty) ...[
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: images.length + 1,
              itemBuilder: (context, index) {
                if (index == images.length) {
                  return _buildAddImageButton(field);
                }
                return _buildImageThumbnail(images[index]);
              },
            ),
          ),
        ] else
          _buildAddImageButton(field),
      ],
    );
  }

  Widget _buildAddImageButton(AuditField field) {
    return GestureDetector(
      onTap: () => _captureImage(field),
      child: Container(
        width: 120,
        height: 120,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: AppColors.primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.primaryColor.withValues(alpha: 0.3),
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_a_photo,
              size: 40,
              color: AppColors.primaryColor.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 8),
            Text(
              'Add Photo',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.primaryColor.withValues(alpha: 0.7),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageThumbnail(CapturedImage image) {
    return Container(
      width: 120,
      height: 120,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: AppColors.dividerColor,
        borderRadius: BorderRadius.circular(12),
        image: image.localPath != null
            ? DecorationImage(
                image: kIsWeb
                    ? NetworkImage(image.localPath!) as ImageProvider
                    : FileImage(File(image.localPath!)),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: Stack(
        children: [
          if (image.localPath == null)
            const Center(
              child: Icon(Icons.image, size: 40, color: AppColors.textHint),
            ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _capturedImages.remove(image);
                });
              },
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 16, color: Colors.white),
              ),
            ),
          ),
          if (image.latitude != null)
            Positioned(
              bottom: 4,
              left: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_on, size: 12, color: Colors.white),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLocationButton(AppLocalizations? l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _locationData != null
            ? AppColors.success.withValues(alpha: 0.1)
            : AppColors.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _locationData != null
              ? AppColors.success.withValues(alpha: 0.3)
              : AppColors.primaryColor.withValues(alpha: 0.3),
        ),
      ),
      child: InkWell(
        onTap: _captureLocation,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _locationData != null
                    ? AppColors.success.withValues(alpha: 0.2)
                    : AppColors.primaryColor.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _locationData != null
                    ? Icons.location_on
                    : Icons.location_searching,
                color: _locationData != null
                    ? AppColors.success
                    : AppColors.primaryColor,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n?.captureLocation ?? 'Capture Location',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    _locationData?.displayAddress ??
                        'Tap to capture GPS coordinates',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: _locationData != null
                  ? AppColors.success
                  : AppColors.textHint,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCapturedImages(AppLocalizations? l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n?.addImage ?? 'Captured Images',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _capturedImages.length,
            itemBuilder: (context, index) {
              return _buildImageThumbnail(_capturedImages[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildConnectivityIndicator() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _isOnline
            ? AppColors.success.withValues(alpha: 0.1)
            : AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isOnline
              ? AppColors.success.withValues(alpha: 0.3)
              : AppColors.warning.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _isOnline ? Icons.wifi : Icons.wifi_off,
            size: 16,
            color: _isOnline ? AppColors.success : AppColors.warning,
          ),
          const SizedBox(width: 8),
          Text(
            _isOnline
                ? 'Online - Will sync immediately'
                : 'Offline - Will sync when online',
            style: TextStyle(
              fontSize: 12,
              color: _isOnline ? AppColors.success : AppColors.warning,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions(AppLocalizations? l10n) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            if (_currentSectionIndex > 0)
              Expanded(
                child: CustomButton(
                  text: 'Previous',
                  isOutlined: true,
                  onPressed: () {
                    setState(() {
                      _currentSectionIndex--;
                    });
                  },
                ),
              ),
            if (_currentSectionIndex > 0) const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryColor, AppColors.primaryLight],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryColor.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _isLoading ? null : _handleNext,
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_isLoading)
                            const Padding(
                              padding: EdgeInsets.only(right: 8.0),
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          else
                            Icon(
                              _currentSectionIndex < _sections.length - 1
                                  ? Icons.arrow_forward
                                  : Icons.check_circle_outline,
                              color: Colors.white,
                            ),
                          const SizedBox(width: 8),
                          Text(
                            _currentSectionIndex < _sections.length - 1
                                ? 'Next Section'
                                : (_isOnline
                                      ? (l10n?.submitAudit ?? 'Submit Audit')
                                      : 'Save Offline'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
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

  void _handleNext() {
    if (_currentSectionIndex < _sections.length - 1) {
      // Validate current section
      if (_formKey.currentState?.validate() ?? false) {
        setState(() {
          _currentSectionIndex++;
        });
      }
    } else {
      // Submit audit
      _submitAudit();
    }
  }

  Future<void> _captureImage(AuditField field) async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(source: ImageSource.camera);

      if (image != null) {
        setState(() {
          _capturedImages.add(
            CapturedImage(
              id: const Uuid().v4(),
              fieldId: field.id,
              localPath: image.path,
              latitude: _locationData?.latitude,
              longitude: _locationData?.longitude,
              capturedAt: DateTime.now(),
            ),
          );
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Image captured with location'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        AppDialog.showError(context, error: e, title: 'Image Capture Failed');
      }
    }
  }

  Future<void> _captureLocation() async {
    setState(() {
      _isLoading = true;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled. Please enable them.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permissions are permanently denied, we cannot request permissions.',
        );
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      String address = '';
      String city = '';
      String country = '';

      try {
        List<geocoding.Placemark> placemarks = await geocoding
            .placemarkFromCoordinates(position.latitude, position.longitude);
        if (placemarks.isNotEmpty) {
          geocoding.Placemark place = placemarks[0];
          address = '${place.street ?? ''}, ${place.subLocality ?? ''}'
              .replaceAll(RegExp(r'^, |, $'), '');
          city = place.locality ?? '';
          country = place.country ?? '';
        }
      } catch (e) {
        debugPrint('Geocoding error: $e');
      }

      setState(() {
        _locationData = LocationData(
          latitude: position.latitude,
          longitude: position.longitude,
          address: address.isNotEmpty
              ? address
              : 'Lat: ${position.latitude.toStringAsFixed(4)}, Lng: ${position.longitude.toStringAsFixed(4)}',
          city: city,
          country: country,
          capturedAt: DateTime.now(),
        );
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location captured successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        AppDialog.showError(context, error: e, title: 'Location Error');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _submitAudit() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _isLoading = true;
      });

      // Execute SQL query if this is a SQL audit scheme and execution is enabled
      if (widget.scheme?.name == 'Database Query Audit' &&
          _fieldValues['sql_execute'] == true) {
        final sqlQuery = _fieldValues['sql_query'] as String?;
        if (sqlQuery != null && sqlQuery.isNotEmpty) {
          try {
            final apiService = ApiService();
            final sqlResult = await apiService.executeSQLQuery(sqlQuery);

            // Add SQL execution result to field values
            _fieldValues['sql_result'] = sqlResult;
            _fieldValues['sql_execution_success'] =
                sqlResult['success'] ?? false;
          } catch (e) {
            debugPrint('Failed to execute SQL query: $e');
            _fieldValues['sql_result'] = {
              'success': false,
              'error': 'Failed to execute query: $e',
            };
            _fieldValues['sql_execution_success'] = false;
          }
        }
      }

      // Get current user ID for RLS policy
      final currentUser = Supabase.instance.client.auth.currentUser;
      final userId = currentUser?.id;

      final audit = AuditSubmission(
        id: const Uuid().v4(),
        schemeId: widget.scheme?.name == 'Standard Audit Form'
            ? null
            : widget.scheme?.id,
        schemeName: widget.scheme?.name ?? 'Custom Audit',
        locationName: _locationData?.address,
        latitude: _locationData?.latitude,
        longitude: _locationData?.longitude,
        fieldValues: _fieldValues,
        images: _capturedImages,
        status: 'pending',
        createdAt: DateTime.now(),
        userId: userId,
      );

      // Check connectivity first to decide save strategy
      final connectivityResult = await Connectivity().checkConnectivity();
      final isOnline = connectivityResult.any(
        (r) => r != ConnectivityResult.none,
      );
      debugPrint(
        'Connectivity check: $connectivityResult, isOnline: $isOnline',
      );

      bool success = false;
      String successMessage = '';

      if (isOnline) {
        // Save directly to server when online
        try {
          debugPrint('Saving audit directly to server: ${audit.id}');
          final apiService = ApiService();
          success = await apiService.auditFormSubmitAudit(audit);

          if (success) {
            successMessage =
                'Your audit has been submitted successfully to the server.';
          } else {
            successMessage =
                'Failed to submit audit to server. Please try again.';
          }
        } catch (e) {
          debugPrint('Failed to submit audit to server: $e');
          success = false;
          successMessage =
              'Failed to submit audit to server. Please check your connection and try again.';
        }
      } else {
        // Save locally when offline
        final dbHelper = DatabaseHelper();
        final localDataSource = LocalDataSource(dbHelper);

        try {
          debugPrint('Saving audit locally (offline mode): ${audit.id}');
          await localDataSource.saveAuditSubmission(audit);

          // Verify the save was successful
          final savedAudit = await localDataSource.getAuditSubmission(audit.id);
          if (savedAudit != null) {
            success = true;
            successMessage =
                'Audit saved locally. It will be synced automatically when you have internet connection.';
            debugPrint('Successfully saved audit locally: ${audit.id}');
          } else {
            throw Exception('Audit save verification failed');
          }
        } catch (e) {
          debugPrint('Failed to save audit locally: $e');
          success = false;
          successMessage =
              'Failed to save audit data locally. Please try again.';
        }
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        if (success) {
          AppDialog.showSuccess(
            context,
            title: isOnline ? 'Audit Submitted!' : 'Saved Offline',
            message: successMessage,
            buttonText: 'Done',
            onButtonPressed: () {
              Navigator.of(context).pop(); // close dialog
              Navigator.of(context).pop(); // go back
            },
          );
        } else {
          AppDialog.showError(
            context,
            error: Exception(successMessage),
            title: 'Submission Failed',
          );
        }
      }
    }
  }
}
