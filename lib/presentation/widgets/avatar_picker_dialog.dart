import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'dart:ui' as ui;
import 'package:personal_planner/presentation/providers/auth_providers.dart';
import 'package:personal_planner/config/app_config.dart';
import 'package:cached_network_image/cached_network_image.dart';

// PROVIDER ĐỂ LƯU TRẠNG THÁI CĂN CHỈNH
final avatarMatrixProvider = StateProvider<Matrix4?>((ref) => null);
final avatarImageSizeProvider = StateProvider<Size?>((ref) => null);

class AvatarPickerDialog extends ConsumerStatefulWidget {
  final String? currentAvatarUrl;
  final VoidCallback? onAvatarUpdated;

  const AvatarPickerDialog({
    Key? key,
    this.currentAvatarUrl,
    this.onAvatarUpdated,
  }) : super(key: key);

  @override
  ConsumerState<AvatarPickerDialog> createState() => _AvatarPickerDialogState();
}

class _AvatarPickerDialogState extends ConsumerState<AvatarPickerDialog> {
  XFile? _selectedImage;
  bool _shouldResetOnDispose = true;
  // Hàm kiểm tra xem ảnh hiện tại có phải là ảnh tùy chỉnh hay không
  bool _isCustomAvatar() {
    if (_selectedImage != null) return true;
    if (widget.currentAvatarUrl == null) return false;
    return widget.currentAvatarUrl!.startsWith('data:') || 
           widget.currentAvatarUrl!.contains('custom_avatars');
  }
  
  @override
  void initState() {
    super.initState();
    _selectedImage = null;

    if (!_isCustomAvatar()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(avatarMatrixProvider.notifier).state = null;
        ref.read(avatarImageSizeProvider.notifier).state = null;
      });
    }
  }

  @override
  void dispose() {
    if (_shouldResetOnDispose) {
      final container = ref;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        container.read(avatarMatrixProvider.notifier).state = null;
        container.read(avatarImageSizeProvider.notifier).state = null;
      });
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      _processNewImage(image);
    }
  }

  Future<void> _pickImageFromCamera() async {
    if (kIsWeb) return;
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.camera);
    if (image != null) {
      _processNewImage(image);
    }
  }

  void _processNewImage(XFile image) {
    ref.read(avatarMatrixProvider.notifier).state = null;
    ref.read(avatarImageSizeProvider.notifier).state = null;
    setState(() {
      _selectedImage = image;
      _shouldResetOnDispose = true;
    });
    _openImageEditor();
  }

   Future<void> _openImageEditor() async {
    if (_selectedImage == null && widget.currentAvatarUrl == null) return;

    final bool isCustom = _isCustomAvatar();

    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (context) => _FullScreenImageViewer(
          selectedImage: _selectedImage,
          currentAvatarUrl: _selectedImage == null ? widget.currentAvatarUrl : null,
          initialMatrix: ref.read(avatarMatrixProvider),
          isCustom: isCustom, // Truyền trạng thái tùy chỉnh vào đây
        ),
      ),
    );

    if (result != null) {
      ref.read(avatarMatrixProvider.notifier).state = result['matrix'];
      ref.read(avatarImageSizeProvider.notifier).state = Size(result['width'], result['height']);
      if (_selectedImage != null) {
        await _uploadAvatarAndExit();
      }
    }
  }

  Future<void> _uploadAvatarAndExit() async {
    if (_selectedImage == null) return;
    try {
      final imageBytes = await _selectedImage!.readAsBytes();
      final fileName = 'avatar_${DateTime.now().millisecondsSinceEpoch}.png';

      await ref.read(uploadAvatarProvider((imageBytes, fileName)).future);
      ref.invalidate(authStateProvider);
      ref.invalidate(userAvatarProvider);
      ref.invalidate(userAvatarWithFallbackProvider);

      _shouldResetOnDispose = false;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cập nhật thành công!'), backgroundColor: Colors.green),
        );
        widget.onAvatarUpdated?.call();
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi upload: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteAvatar() async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Xóa ảnh đại diện?'),
      content: const Text('Bạn có chắc muốn xóa ảnh đại diện hiện tại?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true), 
          child: const Text('Xóa', style: TextStyle(color: Colors.red))
        ),
      ],
    ),
  );

  if (confirmed == true) {
    // 1. Hiển thị Dialog Loading
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false, // Không cho phép đóng khi chạm ra ngoài
      builder: (context) => const AlertDialog(
        content: Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text("Đang xóa ảnh...", style: TextStyle(fontSize: 16)),
            ],
          ),
        ),
      ),
    );

    try {
      // 2. Thực hiện xóa
      await ref.read(clearAvatarProvider.future);
      
      // Reset trạng thái căn chỉnh
      ref.read(avatarMatrixProvider.notifier).state = null;
      ref.read(avatarImageSizeProvider.notifier).state = null;
      setState(() { _selectedImage = null; });

      // 3. Đóng Dialog Loading
      if (mounted) Navigator.of(context, rootNavigator: true).pop();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã xóa ảnh'), backgroundColor: Colors.green)
        );
        widget.onAvatarUpdated?.call();
        Navigator.pop(context); // Đóng luôn Dialog chính (AvatarPickerDialog)
      }
    } catch (e) {
      // Đóng Dialog Loading nếu lỗi
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red)
        );
      }
    }
  }
}

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Ảnh đại diện', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ],
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _openImageEditor,
              child: Container(
                width: 150, height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.1),
                  border: Border.all(color: AppColors.primary, width: 2),
                ),
                child: ClipOval(child: _buildAvatarWithCorrectScale()),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.image),
              label: const Text('Chọn từ Thư viện'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
            ),
            if (!kIsWeb) ...[
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _pickImageFromCamera,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Chụp ảnh'),
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
              ),
            ],
            if (widget.currentAvatarUrl != null && (widget.currentAvatarUrl!.startsWith('data:') || widget.currentAvatarUrl!.contains('custom_avatars'))) ...[
              const SizedBox(height: 12),
                ElevatedButton.icon(
  onPressed: _deleteAvatar,
  icon: const Icon(Icons.delete_outline, color: Colors.red),
  label: const Text('Xóa ảnh hiện tại', style: TextStyle(color: Colors.red)),
  style: ElevatedButton.styleFrom(
    minimumSize: const Size(double.infinity, 48),
    backgroundColor: Colors.white, // Đảm bảo nền màu trắng
    foregroundColor: Colors.red,    // Màu hiệu ứng khi nhấn (splash color)
    elevation: 2,                 // 🔥 Cố định độ nổi để có bóng đổ
    shadowColor: Colors.black.withValues(alpha: 0.6), // Màu bóng đổ cho rõ hơn
  ),
),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarWithCorrectScale() {
    final currentMatrix = ref.watch(avatarMatrixProvider);
    final imageSize = ref.watch(avatarImageSizeProvider);
    final dynamicKey = ValueKey(DateTime.now().millisecondsSinceEpoch);

    Widget imageWidget;
    bool isCustom = false;

    if (_selectedImage != null) {
      isCustom = true;
      imageWidget = kIsWeb
          ? Image.network(_selectedImage!.path, key: dynamicKey, fit: BoxFit.cover)
          : Image.file(File(_selectedImage!.path), key: dynamicKey, fit: BoxFit.cover);
    } else if (widget.currentAvatarUrl != null && widget.currentAvatarUrl!.isNotEmpty) {
      isCustom = widget.currentAvatarUrl!.startsWith('data:') || widget.currentAvatarUrl!.contains('custom_avatars');
      if (widget.currentAvatarUrl!.startsWith('data:')) {
        imageWidget = Image.memory(base64Decode(widget.currentAvatarUrl!.split(',').last), key: dynamicKey, fit: BoxFit.cover);
      } else {
        imageWidget = CachedNetworkImage(
          key: dynamicKey,
          imageUrl: widget.currentAvatarUrl!,
          fit: BoxFit.cover,
          placeholder: (context, url) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          errorWidget: (context, url, error) => const Icon(Icons.person, size: 60, color: Colors.grey),
        );
      }
    } else {
      return const Icon(Icons.person, size: 60, color: Colors.grey);
    }

    if (isCustom && currentMatrix != null && imageSize != null) {
      final ratio = 150.0 / (MediaQuery.of(context).size.width * 0.85);
      double displayW, displayH;
      double aspect = imageSize.width / imageSize.height;
      if (aspect > 1) { displayH = 150.0; displayW = 150.0 * aspect; }
      else { displayW = 150.0; displayH = 150.0 / aspect; }

      final previewMatrix = currentMatrix.clone();
      previewMatrix.storage[12] *= ratio;
      previewMatrix.storage[13] *= ratio;

      return Transform(
        transform: previewMatrix,
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: displayW, maxWidth: displayW,
          minHeight: displayH, maxHeight: displayH,
          child: imageWidget,
        ),
      );
    }
    return imageWidget;
  }
}

class _FullScreenImageViewer extends StatefulWidget {
  final XFile? selectedImage;
  final String? currentAvatarUrl;
  final Matrix4? initialMatrix;
  final bool isCustom;

  const _FullScreenImageViewer({
    this.selectedImage, 
    this.currentAvatarUrl, 
    this.initialMatrix, 
    required this.isCustom
  });

  @override
  State<_FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<_FullScreenImageViewer> {
  late TransformationController _controller;
  ui.Image? _uiImage;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = TransformationController(widget.initialMatrix);
    _initImage();
  }

  Future<void> _initImage() async {
    final ImageProvider provider;
    if (widget.selectedImage != null) {
      provider = kIsWeb ? NetworkImage(widget.selectedImage!.path) : FileImage(File(widget.selectedImage!.path)) as ImageProvider;
    } else if (widget.currentAvatarUrl != null) {
      final url = widget.currentAvatarUrl!;
      provider = url.startsWith('data:') ? MemoryImage(base64Decode(url.split(',').last)) : CachedNetworkImageProvider(url) as ImageProvider;
    } else { return; }

    final completer = Completer<ui.Image>();
    provider.resolve(const ImageConfiguration()).addListener(ImageStreamListener((info, _) {
      if (!completer.isCompleted) completer.complete(info.image);
    }));

    final image = await completer.future;
    if (mounted) {
      setState(() { _uiImage = image; _initialized = true; });
      if (widget.initialMatrix == null) {
        final boxSize = MediaQuery.of(context).size.width * 0.85;
        double ratio = _uiImage!.width / _uiImage!.height;
        double dW = (ratio > 1) ? boxSize * ratio : boxSize;
        double dH = (ratio > 1) ? boxSize : boxSize / ratio;
        _controller.value = Matrix4.identity()..setTranslationRaw((boxSize - dW) / 2, (boxSize - dH) / 2, 0.0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final boxSize = MediaQuery.of(context).size.width * 0.85;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
  backgroundColor: Colors.black,
  foregroundColor: Colors.white,
  title: Text(widget.isCustom ? "Căn chỉnh ảnh" : "Xem ảnh"),
  leading: IconButton(
    icon: const Icon(Icons.close), 
    onPressed: () => Navigator.pop(context)
  ),
  actions: [
    if (_initialized && widget.isCustom) 
      Padding(
        padding: const EdgeInsets.only(right: 12.0, top: 8.0, bottom: 8.0),
        child: ElevatedButton(
          onPressed: () => Navigator.pop(context, {
            'matrix': _controller.value,
            'width': _uiImage!.width.toDouble(),
            'height': _uiImage!.height.toDouble(),
          }),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green, // Màu nền nút
            foregroundColor: Colors.white, // Màu chữ
            elevation: 4,                 // Độ nổi (floating)
            shadowColor: Colors.green.withValues(alpha: 0.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20), // Bo tròn nút
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          child: const Text(
            "Lưu",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
  ],
),
      body: _initialized 
        ? Stack(
            children: [
              Center(
                child: SizedBox(
                  width: boxSize, height: boxSize,
                  child: InteractiveViewer(
                    transformationController: _controller,
                    constrained: false,
                    // Nếu không phải ảnh tùy chỉnh (ảnh GG), có thể tắt zoom/move nếu muốn, 
                    // hoặc cứ để người dùng zoom xem cho rõ. Ở đây giữ nguyên.
                    minScale: 1.0, maxScale: 5.0,
                    child: SizedBox(
                      width: (_uiImage!.width / _uiImage!.height > 1) ? boxSize * (_uiImage!.width / _uiImage!.height) : boxSize,
                      height: (_uiImage!.width / _uiImage!.height > 1) ? boxSize : boxSize / (_uiImage!.width / _uiImage!.height),
                      child: RawImage(image: _uiImage, fit: BoxFit.fill),
                    ),
                  ),
                ),
              ),
              // Lớp phủ tối xung quanh vòng tròn
              IgnorePointer(
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(Colors.black.withValues(alpha: 0.7), BlendMode.srcOut),
                  child: Stack(
                    children: [
                      Container(decoration: const BoxDecoration(color: Colors.black, backgroundBlendMode: BlendMode.dstOut)),
                      Center(child: Container(width: boxSize, height: boxSize, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))),
                    ],
                  ),
                ),
              ),
            ],
          )
        : const Center(child: CircularProgressIndicator()),
    );
  }
}

void showAvatarPickerDialog(BuildContext context, {String? currentAvatarUrl, VoidCallback? onAvatarUpdated}) {
  showDialog(
    context: context, 
    builder: (context) => AvatarPickerDialog(
      currentAvatarUrl: currentAvatarUrl,
      onAvatarUpdated: onAvatarUpdated,
    ),
  );
}