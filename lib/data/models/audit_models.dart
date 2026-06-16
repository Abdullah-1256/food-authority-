class AuditScheme {
  final String id;
  final String name;
  final String description;
  final String? logoUrl;
  final List<AuditSection> sections;
  final DateTime createdAt;
  final bool isActive;

  AuditScheme({
    required this.id,
    required this.name,
    required this.description,
    this.logoUrl,
    required this.sections,
    required this.createdAt,
    this.isActive = true,
  });

  factory AuditScheme.fromJson(Map<String, dynamic> json) {
    return AuditScheme(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      logoUrl: json['logo_url'],
      sections:
          (json['sections'] as List<dynamic>?)
              ?.map((e) => AuditSection.fromJson(e))
              .toList() ??
          [],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      isActive: json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'logo_url': logoUrl,
      'sections': sections.map((e) => e.toJson()).toList(),
      'created_at': createdAt.toIso8601String(),
      'is_active': isActive,
    };
  }
}

class AuditSection {
  final String id;
  final String title;
  final String? description;
  final List<AuditField> fields;
  final int order;

  AuditSection({
    required this.id,
    required this.title,
    this.description,
    required this.fields,
    required this.order,
  });

  factory AuditSection.fromJson(Map<String, dynamic> json) {
    return AuditSection(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      fields:
          (json['fields'] as List<dynamic>?)
              ?.map((e) => AuditField.fromJson(e))
              .toList() ??
          [],
      order: json['order'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'fields': fields.map((e) => e.toJson()).toList(),
      'order': order,
    };
  }
}

class AuditField {
  final String id;
  final String label;
  final String
  fieldType; // text, textarea, number, dropdown, checkbox, radio, date, time, image, location, etc.
  final bool isRequired;
  final String? hint;
  final String? defaultValue;
  final List<String>? options; // For dropdown/radio
  final int? minLength;
  final int? maxLength;
  final int? order;
  final bool allowImageCapture;
  final bool allowLocationCapture;

  AuditField({
    required this.id,
    required this.label,
    required this.fieldType,
    this.isRequired = false,
    this.hint,
    this.defaultValue,
    this.options,
    this.minLength,
    this.maxLength,
    this.order,
    this.allowImageCapture = false,
    this.allowLocationCapture = false,
  });

  factory AuditField.fromJson(Map<String, dynamic> json) {
    return AuditField(
      id: json['id'] ?? '',
      label: json['label'] ?? '',
      fieldType: json['field_type'] ?? 'text',
      isRequired: json['is_required'] ?? false,
      hint: json['hint'],
      defaultValue: json['default_value'],
      options: (json['options'] as List<dynamic>?)?.cast<String>(),
      minLength: json['min_length'],
      maxLength: json['max_length'],
      order: json['order'],
      allowImageCapture: json['allow_image_capture'] ?? false,
      allowLocationCapture: json['allow_location_capture'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'field_type': fieldType,
      'is_required': isRequired,
      'hint': hint,
      'default_value': defaultValue,
      'options': options,
      'min_length': minLength,
      'max_length': maxLength,
      'order': order,
      'allow_image_capture': allowImageCapture,
      'allow_location_capture': allowLocationCapture,
    };
  }

  // Create a copy with modifications
  AuditField copyWith({
    String? id,
    String? label,
    String? fieldType,
    bool? isRequired,
    String? hint,
    String? defaultValue,
    List<String>? options,
    int? minLength,
    int? maxLength,
    int? order,
    bool? allowImageCapture,
    bool? allowLocationCapture,
  }) {
    return AuditField(
      id: id ?? this.id,
      label: label ?? this.label,
      fieldType: fieldType ?? this.fieldType,
      isRequired: isRequired ?? this.isRequired,
      hint: hint ?? this.hint,
      defaultValue: defaultValue ?? this.defaultValue,
      options: options ?? this.options,
      minLength: minLength ?? this.minLength,
      maxLength: maxLength ?? this.maxLength,
      order: order ?? this.order,
      allowImageCapture: allowImageCapture ?? this.allowImageCapture,
      allowLocationCapture: allowLocationCapture ?? this.allowLocationCapture,
    );
  }
}

class AuditSubmission {
  final String id;
  final String? schemeId;
  final String schemeName;
  final String? locationName;
  final double? latitude;
  final double? longitude;
  final Map<String, dynamic> fieldValues;
  final List<CapturedImage> images;
  final String status; // draft, pending, approved, rejected
  final DateTime createdAt;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? notes;
  final String? userId; // Added for Supabase Auth binding

  AuditSubmission({
    required this.id,
    this.schemeId,
    required this.schemeName,
    this.locationName,
    this.latitude,
    this.longitude,
    required this.fieldValues,
    required this.images,
    required this.status,
    required this.createdAt,
    this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.notes,
    this.userId,
  });

  factory AuditSubmission.fromJson(Map<String, dynamic> json) {
    return AuditSubmission(
      id: json['id'] ?? '',
      schemeId: json['scheme_id'],
      schemeName: json['scheme_name'] ?? '',
      locationName: json['location_name'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      fieldValues: json['field_values'] ?? {},
      images:
          (json['images'] as List<dynamic>?)
              ?.map((e) => CapturedImage.fromJson(e))
              .toList() ??
          [],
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
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (schemeId != null) 'scheme_id': schemeId,
      'scheme_name': schemeName,
      'location_name': locationName,
      'latitude': latitude,
      'longitude': longitude,
      'field_values': fieldValues,
      'images': images.map((e) => e.toJson()).toList(),
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'submitted_at': submittedAt?.toIso8601String(),
      'reviewed_at': reviewedAt?.toIso8601String(),
      'reviewed_by': reviewedBy,
      'notes': notes,
      'user_id': userId,
    };
  }

  AuditSubmission copyWith({
    String? id,
    String? schemeId,
    String? schemeName,
    String? locationName,
    double? latitude,
    double? longitude,
    Map<String, dynamic>? fieldValues,
    List<CapturedImage>? images,
    String? status,
    DateTime? createdAt,
    DateTime? submittedAt,
    DateTime? reviewedAt,
    String? reviewedBy,
    String? notes,
    String? userId,
  }) {
    return AuditSubmission(
      id: id ?? this.id,
      schemeId: schemeId ?? this.schemeId,
      schemeName: schemeName ?? this.schemeName,
      locationName: locationName ?? this.locationName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      fieldValues: fieldValues ?? this.fieldValues,
      images: images ?? this.images,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      submittedAt: submittedAt ?? this.submittedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      notes: notes ?? this.notes,
      userId: userId ?? this.userId,
    );
  }
}

class CapturedImage {
  final String id;
  final String? localPath;
  final String? remotePath;
  final String? fieldId;
  final String? caption;
  final double? latitude;
  final double? longitude;
  final DateTime capturedAt;
  final bool isUploaded;

  CapturedImage({
    required this.id,
    this.localPath,
    this.remotePath,
    this.fieldId,
    this.caption,
    this.latitude,
    this.longitude,
    required this.capturedAt,
    this.isUploaded = false,
  });

  factory CapturedImage.fromJson(Map<String, dynamic> json) {
    return CapturedImage(
      id: json['id'] ?? '',
      localPath: json['local_path'],
      remotePath: json['remote_path'],
      fieldId: json['field_id'],
      caption: json['caption'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      capturedAt: json['captured_at'] != null
          ? DateTime.parse(json['captured_at'])
          : DateTime.now(),
      isUploaded: json['is_uploaded'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'local_path': localPath,
      'remote_path': remotePath,
      'field_id': fieldId,
      'caption': caption,
      'latitude': latitude,
      'longitude': longitude,
      'captured_at': capturedAt.toIso8601String(),
      'is_uploaded': isUploaded,
    };
  }

  CapturedImage copyWith({
    String? id,
    String? localPath,
    String? remotePath,
    String? fieldId,
    String? caption,
    double? latitude,
    double? longitude,
    DateTime? capturedAt,
    bool? isUploaded,
  }) {
    return CapturedImage(
      id: id ?? this.id,
      localPath: localPath ?? this.localPath,
      remotePath: remotePath ?? this.remotePath,
      fieldId: fieldId ?? this.fieldId,
      caption: caption ?? this.caption,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      capturedAt: capturedAt ?? this.capturedAt,
      isUploaded: isUploaded ?? this.isUploaded,
    );
  }
}

class LocationData {
  final double latitude;
  final double longitude;
  final String? address;
  final String? city;
  final String? country;
  final DateTime capturedAt;

  LocationData({
    required this.latitude,
    required this.longitude,
    this.address,
    this.city,
    this.country,
    required this.capturedAt,
  });

  factory LocationData.fromJson(Map<String, dynamic> json) {
    return LocationData(
      latitude: json['latitude'] ?? 0.0,
      longitude: json['longitude'] ?? 0.0,
      address: json['address'],
      city: json['city'],
      country: json['country'],
      capturedAt: json['captured_at'] != null
          ? DateTime.parse(json['captured_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'city': city,
      'country': country,
      'captured_at': capturedAt.toIso8601String(),
    };
  }

  String get displayAddress {
    if (address != null && city != null) {
      return '$address, $city';
    } else if (address != null) {
      return address!;
    } else if (city != null) {
      return city!;
    }
    return '$latitude, $longitude';
  }
}
