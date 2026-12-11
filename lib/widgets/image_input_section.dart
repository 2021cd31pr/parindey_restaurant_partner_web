import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../services/image_upload_helper.dart';
import '../theme/app_theme.dart';

class ImageInputSection extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String urlHint;
  final String? token;
  final ValueChanged<bool>? onUploadingChanged;
  final VoidCallback? onChanged;

  const ImageInputSection({
    super.key,
    required this.controller,
    this.label = 'Image',
    this.urlHint = 'https://images.unsplash.com/...',
    this.token,
    this.onUploadingChanged,
    this.onChanged,
  });

  @override
  State<ImageInputSection> createState() => _ImageInputSectionState();
}

class _ImageInputSectionState extends State<ImageInputSection> {
  final PartnerApiService _apiService = PartnerApiService();

  // 0 = Camera / Gallery, 1 = Image URL
  late int _mode;
  Uint8List? _pickedBytes;
  bool _isProcessing = false;
  String? _optimizationSummary;

  @override
  void initState() {
    super.initState();
    _mode = widget.controller.text.trim().isNotEmpty ? 1 : 0;
  }

  void _setUploading(bool val) {
    if (mounted) {
      setState(() => _isProcessing = val);
    }
    widget.onUploadingChanged?.call(val);
  }

  Future<void> _pickOptimizeAndUpload(ImageSource source) async {
    try {
      final optimized = await ImageUploadHelper.pickAndOptimize(source);
      if (optimized == null) return;

      if (mounted) {
        setState(() {
          _pickedBytes = optimized.bytes;
          _optimizationSummary = optimized.summaryText;
        });
      }
      _setUploading(true);

      final uploadedUrl = await _apiService.uploadImage(
        optimized.bytes,
        filename: optimized.filename,
        token: widget.token,
      );

      if (mounted) {
        widget.controller.text = uploadedUrl;
        widget.onChanged?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${optimized.summaryText} \u2022 Uploaded!'),
            backgroundColor: AppColors.pureBlack,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Image upload failed: ${e.toString().replaceAll('PartnerApiException: ', '')}'),
            backgroundColor: AppColors.pureBlack,
          ),
        );
      }
    } finally {
      _setUploading(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUrl = widget.controller.text.trim();
    final hasPreview = _pickedBytes != null || currentUrl.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.pureBlack,
          ),
        ),
        const SizedBox(height: 8),

        // Mode Switcher
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppColors.subtleSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _mode = 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: _mode == 0 ? AppColors.pureBlack : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_alt_outlined,
                          size: 16,
                          color: _mode == 0 ? AppColors.pureWhite : AppColors.pureBlack,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Camera / Gallery',
                          style: TextStyle(
                            color: _mode == 0 ? AppColors.pureWhite : AppColors.pureBlack,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _mode = 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: _mode == 1 ? AppColors.pureBlack : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.link_rounded,
                          size: 16,
                          color: _mode == 1 ? AppColors.pureWhite : AppColors.pureBlack,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Image URL',
                          style: TextStyle(
                            color: _mode == 1 ? AppColors.pureWhite : AppColors.pureBlack,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        if (_mode == 0) ...[
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.pureBlack,
                    side: const BorderSide(color: AppColors.pureBlack),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  icon: const Icon(Icons.photo_camera_rounded, size: 18),
                  label: const Text('Camera', style: TextStyle(fontSize: 13)),
                  onPressed: _isProcessing ? null : () => _pickOptimizeAndUpload(ImageSource.camera),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.pureBlack,
                    side: const BorderSide(color: AppColors.strongBorder),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  icon: const Icon(Icons.photo_library_rounded, size: 18),
                  label: const Text('Gallery', style: TextStyle(fontSize: 13)),
                  onPressed: _isProcessing ? null : () => _pickOptimizeAndUpload(ImageSource.gallery),
                ),
              ),
            ],
          ),
          if (currentUrl.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Uploaded URL: $currentUrl',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
            ),
          ],
        ] else ...[
          TextFormField(
            controller: widget.controller,
            onChanged: (_) {
              setState(() {
                _pickedBytes = null;
                _optimizationSummary = null;
              });
              widget.onChanged?.call();
            },
            decoration: InputDecoration(
              labelText: 'Image URL',
              hintText: widget.urlHint,
              prefixIcon: const Icon(Icons.image_outlined),
            ),
          ),
        ],

        if (_optimizationSummary != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.subtleSurface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.compress_rounded, size: 14, color: AppColors.pureBlack),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    _optimizationSummary!,
                    style: const TextStyle(fontSize: 11, color: AppColors.pureBlack, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (_isProcessing) ...[
          const SizedBox(height: 10),
          Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.subtleSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.pureBlack),
                  ),
                  SizedBox(height: 8),
                  Text('Optimizing & uploading image...', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                ],
              ),
            ),
          ),
        ] else if (hasPreview) ...[
          const SizedBox(height: 10),
          Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: _pickedBytes != null
                      ? Image.memory(_pickedBytes!, height: 140, width: double.infinity, fit: BoxFit.cover)
                      : Image.network(
                          currentUrl,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (ctx, err, stack) => Container(
                            height: 70,
                            color: AppColors.subtleSurface,
                            alignment: Alignment.center,
                            child: const Text('Image preview unavailable', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
                          ),
                        ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: CircleAvatar(
                  backgroundColor: AppColors.pureBlack,
                  radius: 15,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.close, size: 16, color: AppColors.pureWhite),
                    onPressed: () {
                      setState(() {
                        _pickedBytes = null;
                        _optimizationSummary = null;
                        widget.controller.clear();
                      });
                      widget.onChanged?.call();
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}