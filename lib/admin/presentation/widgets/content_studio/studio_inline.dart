import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/network/storage_urls.dart';
import '../../../../core/widgets/app_image.dart';
import '../../cubit/admin_cubit.dart';

/// A text that turns into a field when tapped. The surrounding storefront
/// widget is kept untouched, so the owner sees the real layout while editing.
class StudioInlineText extends StatefulWidget {
  const StudioInlineText({
    super.key,
    required this.value,
    required this.onSave,
    required this.onTap,
    this.placeholder = '',
    this.style,
    this.maxLines = 1,
    this.onDark = false,
    this.textAlign,
    this.selected = false,
  });

  final String value;
  final ValueChanged<String> onSave;
  final VoidCallback onTap;
  final String placeholder;
  final TextStyle? style;
  final int maxLines;
  final bool onDark;
  final TextAlign? textAlign;
  final bool selected;

  @override
  State<StudioInlineText> createState() => _StudioInlineTextState();
}

class _StudioInlineTextState extends State<StudioInlineText> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );
  late String _displayValue = widget.value;
  bool _editing = false;
  bool _hover = false;

  @override
  void didUpdateWidget(StudioInlineText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_editing && oldWidget.value != widget.value) {
      _controller.text = widget.value;
      _displayValue = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _commit() {
    if (!_editing) return;
    final next = _controller.text.trim();
    setState(() {
      _editing = false;
      _displayValue = next;
    });
    if (next != widget.value) widget.onSave(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseStyle = widget.style ?? theme.textTheme.bodyMedium!;
    final active = _hover || widget.selected;
    final outline = widget.onDark ? AppColors.white : theme.colorScheme.primary;

    if (_editing) {
      return TextField(
        controller: _controller,
        autofocus: true,
        maxLines: widget.maxLines == 1 ? 1 : null,
        textAlign: widget.textAlign ?? TextAlign.start,
        style: baseStyle.copyWith(
          color: widget.onDark ? AppColors.white : theme.colorScheme.onSurface,
        ),
        onSubmitted: (_) => _commit(),
        onTapOutside: (_) => _commit(),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: widget.onDark
              ? AppColors.forestDeep.withValues(alpha: 0.72)
              : theme.colorScheme.surfaceContainerHigh,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: outline.withValues(alpha: 0.7)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: outline, width: 1.6),
          ),
        ),
      );
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          widget.onTap();
          setState(() => _editing = true);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? outline.withValues(alpha: 0.55) : Colors.transparent,
            ),
            color: active
                ? outline.withValues(alpha: widget.onDark ? 0.12 : 0.06)
                : Colors.transparent,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  _displayValue.isEmpty ? widget.placeholder : _displayValue,
                  maxLines: widget.maxLines,
                  overflow: TextOverflow.ellipsis,
                  textAlign: widget.textAlign,
                  style: _displayValue.isEmpty
                      ? baseStyle.copyWith(
                          color: (widget.onDark
                                  ? AppColors.white
                                  : theme.colorScheme.onSurface)
                              .withValues(alpha: 0.55),
                        )
                      : baseStyle,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.edit_outlined,
                size: 12,
                color: outline.withValues(alpha: active ? 0.95 : 0.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An image that can be replaced in place, with a clear hover affordance on
/// desktop and an always-visible badge on touch screens.
class StudioInlineImage extends StatefulWidget {
  const StudioInlineImage({
    super.key,
    required this.path,
    required this.onUploaded,
    required this.onTap,
    this.width,
    this.height,
    this.borderRadius = 0,
    this.fallbackAsset,
  });

  final String path;
  final ValueChanged<String> onUploaded;
  final VoidCallback onTap;
  final double? width;
  final double? height;
  final double borderRadius;
  final String? fallbackAsset;

  @override
  State<StudioInlineImage> createState() => _StudioInlineImageState();
}

class _StudioInlineImageState extends State<StudioInlineImage> {
  bool _hover = false;
  bool _uploading = false;

  Future<void> _pick() async {
    widget.onTap();
    final s = AppStrings.read(context);
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1800,
      imageQuality: 88,
    );
    if (picked == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      final bytes = await picked.readAsBytes();
      final path = await di.sl<AdminCubit>().uploadImage(
        bytes: bytes,
        fileName: picked.name,
        folder: 'content',
      );
      if (!mounted) return;
      if (path == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              di.sl<AdminCubit>().state.message ?? s.t('errorGeneric'),
            ),
          ),
        );
      } else {
        widget.onUploaded(path);
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.read(context);
    final theme = Theme.of(context);
    AppImage buildImage({double? width}) => AppImage(
      url: StorageUrls.publicUrl(widget.path) ?? '',
      fit: BoxFit.cover,
      width: width,
      height: widget.height,
      borderRadius: widget.borderRadius,
      fallbackAsset: widget.fallbackAsset,
    );
    final content = widget.width == null && widget.height == null
        ? SizedBox.expand(child: buildImage())
        : widget.width == double.infinity
        ? LayoutBuilder(
            builder: (context, constraints) =>
                buildImage(width: constraints.maxWidth),
          )
        : buildImage(width: widget.width);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: _pick,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            content,
            PositionedDirectional(
              top: 6,
              end: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.forestDeep.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.camera_alt_outlined,
                      size: 13,
                      color: AppColors.white,
                    ),
                    if (_hover) ...[
                      const SizedBox(width: 4),
                      Text(
                        widget.path.isEmpty ? s.t('addImage') : s.t('replacePhoto'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (widget.path.isNotEmpty && _hover)
              PositionedDirectional(
                top: 6,
                start: 6,
                child: IconButton(
                  tooltip: s.t('clearImage'),
                  onPressed: () => widget.onUploaded(''),
                  icon: const Icon(Icons.close_rounded, size: 16),
                  color: AppColors.white,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.forestDeep.withValues(
                      alpha: 0.78,
                    ),
                    minimumSize: const Size(30, 30),
                  ),
                ),
              ),
            if (_uploading)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.45),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(color: AppColors.white),
                        const SizedBox(height: 8),
                        Text(
                          s.t('uploading'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.white,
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
    );
  }
}
