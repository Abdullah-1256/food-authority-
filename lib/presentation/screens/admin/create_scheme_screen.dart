import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/admin_service.dart';

class CreateSchemeScreen extends StatefulWidget {
  final VoidCallback onSchemeCreated;

  const CreateSchemeScreen({
    super.key,
    required this.onSchemeCreated,
  });

  @override
  State<CreateSchemeScreen> createState() => _CreateSchemeScreenState();
}

class _CreateSchemeScreenState extends State<CreateSchemeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final AdminService _adminService = AdminService();

  File? _selectedImage;
  bool _isActive = true;
  bool _isLoading = false;
  List<Map<String, dynamic>> _sections = [];

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  Future<void> _takePhoto() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error taking photo: $e')),
        );
      }
    }
  }

  Future<String?> _uploadImage(File imageFile) async {
    try {
      final fileName = 'schemes/${DateTime.now().millisecondsSinceEpoch}_${imageFile.path.split('/').last}';
      
      await Supabase.instance.client.storage
          .from('audit_images')
          .upload(fileName, imageFile);

      final publicUrl = Supabase.instance.client.storage
          .from('audit_images')
          .getPublicUrl(fileName);

      return publicUrl;
    } catch (e) {
      debugPrint('Error uploading image: $e');
      return null;
    }
  }

  Future<void> _createScheme() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? logoUrl;

      // Upload image if selected
      if (_selectedImage != null) {
        logoUrl = await _uploadImage(_selectedImage!);
      }

      // Create scheme
      final success = await _adminService.createAuditScheme(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        sections: _sections,
        logoUrl: logoUrl,
        isActive: _isActive,
      );

      if (success) {
        if (mounted) {
          Navigator.pop(context);
          widget.onSchemeCreated();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Scheme "${_nameController.text}" created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to create scheme'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating scheme: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _addSection() {
    showDialog(
      context: context,
      builder: (context) => _AddSectionDialog(
        onSectionAdded: (section) {
          setState(() {
            _sections.add(section);
          });
        },
      ),
    );
  }

  void _editSection(int index) {
    showDialog(
      context: context,
      builder: (context) => _AddSectionDialog(
        section: _sections[index],
        onSectionAdded: (section) {
          setState(() {
            _sections[index] = section;
          });
        },
      ),
    );
  }

  void _deleteSection(int index) {
    setState(() {
      _sections.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Create Audit Scheme',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _createScheme,
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'Create',
                    style: TextStyle(color: Colors.white),
                  ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Basic Info Section
              _buildSectionCard('Basic Information', [
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Scheme Name *',
                    hintText: 'Enter scheme name (e.g., ISO 9001)',
                    prefixIcon: const Icon(Icons.folder_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Scheme name is required';
                    }
                    if (value.length < 3) {
                      return 'Scheme name must be at least 3 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Description *',
                    hintText: 'Enter detailed description of audit scheme...',
                    prefixIcon: const Icon(Icons.description_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Description is required';
                    }
                    if (value.length < 10) {
                      return 'Description must be at least 10 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildImageSection(),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Make Scheme Active'),
                  subtitle: const Text('Active schemes will be available for audits'),
                  value: _isActive,
                  onChanged: (value) {
                    setState(() {
                      _isActive = value;
                    });
                  },
                  activeColor: AppColors.primaryColor,
                ),
              ]),
              
              const SizedBox(height: 24),
              
              // Sections Section
              _buildSectionsSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard(String title, List<Widget> children) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Scheme Logo (Optional)',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: AppColors.primaryColor.withOpacity(0.3),
              width: 2,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              if (_selectedImage != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          _selectedImage!,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _selectedImage!.path.split('/').last,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Icon(
                        Icons.image_outlined,
                        size: 48,
                        color: AppColors.primaryColor.withOpacity(0.5),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'No image selected',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              const Divider(height: 12, thickness: 1),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _pickImage,
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Gallery'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _takePhoto,
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Camera'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    if (_selectedImage != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            setState(() => _selectedImage = null);
                          },
                          icon: const Icon(Icons.clear),
                          label: const Text('Remove'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionsSection() {
    return _buildSectionCard('Audit Sections', [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Sections define the structure of your audit form',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
          TextButton.icon(
            onPressed: _addSection,
            icon: const Icon(Icons.add),
            label: const Text('Add Section'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryColor,
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      if (_sections.isEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Column(
            children: [
              Icon(
                Icons.list_alt_outlined,
                size: 48,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 8),
              Text(
                'No sections yet',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Add sections to structure your audit form',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ),
        )
      else
        ..._sections.asMap().entries.map((entry) {
          final index = entry.key;
          final section = entry.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[200]!),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListTile(
              title: Text(
                section['title'] ?? 'Untitled Section',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${section['fields']?.length ?? 0} fields',
                style: TextStyle(color: Colors.grey[600]),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => _editSection(index),
                    icon: const Icon(Icons.edit, size: 20),
                    tooltip: 'Edit Section',
                  ),
                  IconButton(
                    onPressed: () => _deleteSection(index),
                    icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                    tooltip: 'Delete Section',
                  ),
                ],
              ),
            ),
          );
        }).toList(),
    ]);
  }
}

class _AddSectionDialog extends StatefulWidget {
  final Map<String, dynamic>? section;
  final Function(Map<String, dynamic>) onSectionAdded;

  const _AddSectionDialog({
    required this.onSectionAdded,
    this.section,
  });

  @override
  State<_AddSectionDialog> createState() => _AddSectionDialogState();
}

class _AddSectionDialogState extends State<_AddSectionDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  List<Map<String, dynamic>> _fields = [];

  @override
  void initState() {
    super.initState();
    if (widget.section != null) {
      _titleController.text = widget.section!['title'] ?? '';
      _descriptionController.text = widget.section!['description'] ?? '';
      _fields = List<Map<String, dynamic>>.from(widget.section!['fields'] ?? []);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _addField() {
    showDialog(
      context: context,
      builder: (context) => _AddFieldDialog(
        onFieldAdded: (field) {
          setState(() {
            _fields.add(field);
          });
        },
      ),
    );
  }

  void _removeField(int index) {
    setState(() {
      _fields.removeAt(index);
    });
  }

  void _saveSection() {
    if (_titleController.text.trim().isEmpty) return;

    final section = {
      'id': 'section_${DateTime.now().millisecondsSinceEpoch}',
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'order': _fields.length,
      'fields': _fields,
    };

    widget.onSectionAdded(section);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.section == null ? 'Add Section' : 'Edit Section'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Section Title *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Fields:', style: TextStyle(fontWeight: FontWeight.bold)),
                  TextButton.icon(
                    onPressed: _addField,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Field'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_fields.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: const Text(
                    'No fields added yet',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              else
                ..._fields.asMap().entries.map((entry) {
                  final index = entry.key;
                  final field = entry.value;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[200]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                field['label'] ?? 'Untitled Field',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                field['field_type'] ?? 'text',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => _removeField(index),
                          icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                        ),
                      ],
                    ),
                  );
                }).toList(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveSection,
          child: const Text('Save Section'),
        ),
      ],
    );
  }
}

class _AddFieldDialog extends StatefulWidget {
  final Function(Map<String, dynamic>) onFieldAdded;

  const _AddFieldDialog({required this.onFieldAdded});

  @override
  State<_AddFieldDialog> createState() => _AddFieldDialogState();
}

class _AddFieldDialogState extends State<_AddFieldDialog> {
  final _labelController = TextEditingController();
  final _hintController = TextEditingController();
  String _fieldType = 'text';
  bool _isRequired = false;
  bool _allowImageCapture = false;
  bool _allowLocationCapture = false;

  @override
  void dispose() {
    _labelController.dispose();
    _hintController.dispose();
    super.dispose();
  }

  void _saveField() {
    if (_labelController.text.trim().isEmpty) return;

    final field = {
      'id': 'field_${DateTime.now().millisecondsSinceEpoch}',
      'label': _labelController.text.trim(),
      'field_type': _fieldType,
      'is_required': _isRequired,
      'hint': _hintController.text.trim(),
      'allow_image_capture': _allowImageCapture,
      'allow_location_capture': _allowLocationCapture,
      'order': 0,
    };

    widget.onFieldAdded(field);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Field'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _labelController,
                decoration: const InputDecoration(
                  labelText: 'Field Label *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _hintController,
                decoration: const InputDecoration(
                  labelText: 'Hint Text',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _fieldType,
                decoration: const InputDecoration(
                  labelText: 'Field Type *',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'text', child: Text('Text')),
                  DropdownMenuItem(value: 'textarea', child: Text('Textarea')),
                  DropdownMenuItem(value: 'number', child: Text('Number')),
                  DropdownMenuItem(value: 'dropdown', child: Text('Dropdown')),
                  DropdownMenuItem(value: 'checkbox', child: Text('Checkbox')),
                  DropdownMenuItem(value: 'radio', child: Text('Radio')),
                  DropdownMenuItem(value: 'date', child: Text('Date')),
                  DropdownMenuItem(value: 'time', child: Text('Time')),
                  DropdownMenuItem(value: 'image', child: Text('Image')),
                  DropdownMenuItem(value: 'location', child: Text('Location')),
                ],
                onChanged: (value) {
                  setState(() {
                    _fieldType = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              CheckboxListTile(
                title: const Text('Required Field'),
                value: _isRequired,
                onChanged: (value) {
                  setState(() {
                    _isRequired = value!;
                  });
                },
              ),
              CheckboxListTile(
                title: const Text('Allow Image Capture'),
                value: _allowImageCapture,
                onChanged: (value) {
                  setState(() {
                    _allowImageCapture = value!;
                  });
                },
              ),
              CheckboxListTile(
                title: const Text('Allow Location Capture'),
                value: _allowLocationCapture,
                onChanged: (value) {
                  setState(() {
                    _allowLocationCapture = value!;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveField,
          child: const Text('Add Field'),
        ),
      ],
    );
  }
}
