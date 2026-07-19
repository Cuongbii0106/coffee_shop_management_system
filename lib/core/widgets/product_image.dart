import 'dart:io';
import 'package:flutter/material.dart';
import '../storage/local_image_storage.dart';
import '../theme/app_colors.dart';

/// Resolves and displays a product image from any supported source.
///
/// - `http://` / `https://` → Image.network
/// - `local://` → resolves via [LocalImageStorage] → Image.file
/// - absolute file path → Image.file if exists
/// - null / missing / error → placeholder coffee icon
class ProductImage extends StatelessWidget {
  final String? imagePath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final bool showPlaceholder;

  const ProductImage({
    super.key,
    this.imagePath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.showPlaceholder = true,
  });

  @override
  Widget build(BuildContext context) {
    if (imagePath == null || imagePath!.isEmpty) {
      return _placeholder();
    }

    final path = imagePath!.trim();

    if (path.startsWith('http://') || path.startsWith('https://')) {
      Widget image = Image.network(
        path,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(),
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return _loading();
        },
      );
      if (borderRadius != null) {
        image = ClipRRect(borderRadius: borderRadius!, child: image);
      }
      return image;
    }

    if (LocalImageStorage.isLocalPath(path)) {
      return _LocalFileImage(
        path: path,
        width: width,
        height: height,
        fit: fit,
        borderRadius: borderRadius,
        placeholder: _placeholder(),
      );
    }

    // Try as absolute file path
    final file = File(path);
    if (file.existsSync()) {
      Widget image = Image.file(
        file,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
      if (borderRadius != null) {
        image = ClipRRect(borderRadius: borderRadius!, child: image);
      }
      return image;
    }

    return _placeholder();
  }

  Widget _placeholder() {
    if (!showPlaceholder) return const SizedBox.shrink();
    return Container(
      width: width,
      height: height,
      color: AppColors.muted,
      child: const Icon(Icons.coffee, color: AppColors.textMuted, size: 32),
    );
  }

  Widget _loading() {
    return Container(
      width: width,
      height: height,
      color: AppColors.muted,
      child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
    );
  }
}

class _LocalFileImage extends StatelessWidget {
  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget placeholder;

  const _LocalFileImage({
    required this.path,
    this.width,
    this.height,
    required this.fit,
    this.borderRadius,
    required this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: LocalImageStorage.resolvePath(path),
      builder: (_, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Container(
            width: width,
            height: height,
            color: AppColors.muted,
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        final resolved = snapshot.data;
        if (resolved == null) return placeholder;
        Widget image = Image.file(
          File(resolved),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => placeholder,
        );
        if (borderRadius != null) {
          image = ClipRRect(borderRadius: borderRadius!, child: image);
        }
        return image;
      },
    );
  }
}
