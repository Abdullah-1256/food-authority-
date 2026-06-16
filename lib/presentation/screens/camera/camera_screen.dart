import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/localization/app_localizations.dart';

class CameraScreen extends StatefulWidget {
  final String? fieldId;
  final Function(String)? onImageCaptured;

  const CameraScreen({super.key, this.fieldId, this.onImageCaptured});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final ImagePicker _picker = ImagePicker();
  XFile? _image;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _captureImage();
  }

  Future<void> _captureImage() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (image != null) {
        setState(() {
          _image = image;
        });
      } else {
        // User cancelled - pop back
        if (mounted) {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error capturing image: $e'),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.pop(context);
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickFromGallery() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (image != null) {
        setState(() {
          _image = image;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _retakePhoto() {
    setState(() {
      _image = null;
    });
    _captureImage();
  }

  void _usePhoto() {
    if (_image != null && widget.onImageCaptured != null) {
      widget.onImageCaptured!(_image!.path);
    }
    Navigator.pop(context, _image?.path);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
        title: Text(l10n?.takePhoto ?? 'Take Photo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.photo_library),
            onPressed: _pickFromGallery,
            tooltip: l10n?.addImage ?? 'Add from gallery',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _image == null
          ? _buildCameraPreview(l10n)
          : _buildImagePreview(l10n),
    );
  }

  Widget _buildCameraPreview(AppLocalizations? l10n) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.camera_alt, size: 80, color: Colors.white54),
          const SizedBox(height: 16),
          Text(
            l10n?.cameraMessage ?? 'Camera not available',
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _captureImage,
            icon: const Icon(Icons.refresh),
            label: Text(l10n?.tryAgain ?? 'Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview(AppLocalizations? l10n) {
    return Column(
      children: [
        Expanded(child: Image.file(File(_image!.path), fit: BoxFit.contain)),
        Container(
          padding: const EdgeInsets.all(20),
          color: AppColors.primaryColor.withValues(alpha: 0.1),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Retake button
              ElevatedButton.icon(
                onPressed: _retakePhoto,
                icon: const Icon(Icons.refresh),
                label: Text(l10n?.retakePhoto ?? 'Retake'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryColor.withValues(
                    alpha: 0.8,
                  ),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
              // Use photo button
              ElevatedButton.icon(
                onPressed: _usePhoto,
                icon: const Icon(Icons.check),
                label: Text(l10n?.usePhoto ?? 'Use Photo'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Helper function to show camera as a bottom sheet or dialog
Future<String?> showCamera(
  BuildContext context, {
  String? fieldId,
  Function(String)? onImageCaptured,
}) {
  return Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (context) =>
          CameraScreen(fieldId: fieldId, onImageCaptured: onImageCaptured),
    ),
  );
}
