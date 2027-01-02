import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_text_styles.dart';
import '../utils/audio_service.dart';

enum PpButtonVariant { primary, secondary, accentOrange }

/// Reusable Soft Angular Minimal 2.5D button with subtle matte geometric facet.
/// Enforces a minimum 48×48 logical-pixel interactive target (Handoff V2.1 Section 7.1–7.2).
class PpButton extends StatefulWidget {
  const PpButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = PpButtonVariant.primary,
    this.trailingIcon,
    this.leadingIcon,
    this.height = 48,
    this.chamfer = AppShapes.buttonChamfer,
    this.compact = false,
    this.semanticLabel,
    this.secondaryFill,
    this.secondaryBorder,
  });

  final String label;
  final VoidCallback? onPressed;
  final PpButtonVariant variant;
  final IconData? trailingIcon;
  final IconData? leadingIcon;
  final double height;
  final double chamfer;
  final bool compact;
  final String? semanticLabel;
  final Color? secondaryFill;
  final Color? secondaryBorder;

  @override
  State<PpButton> createState() => _PpButtonState();
}

class _PpButtonState extends State<PpButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed == v || widget.onPressed == null) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final depth = enabled ? (_pressed ? 1.0 : 3.5) : 0.0;
    final offsetY = enabled ? (_pressed ? 2.5 : 0.0) : 0.0;

    final Color topColor;
    final Color highlightColor;
    final Color edgeColor;
    final Color borderColor;
    final Color textColor;

    switch (widget.variant) {
      case PpButtonVariant.primary:
        topColor = enabled ? AppColors.actionGold : AppColors.mutedBlue;
        highlightColor =
            enabled ? AppColors.actionGoldLight : AppColors.mutedBlue;
        edgeColor = enabled ? AppColors.goldDepth : AppColors.surfaceBlueDark;
        borderColor =
            enabled ? const Color(0xFFFFE796) : AppColors.surfaceEdge;
        textColor = AppColors.actionGoldText;
      case PpButtonVariant.accentOrange:
        topColor = enabled ? AppColors.brandOrange : AppColors.mutedBlue;
        highlightColor =
            enabled ? AppColors.brandOrangeLight : AppColors.mutedBlue;
        edgeColor =
            enabled ? AppColors.brandOrangeDepth : AppColors.surfaceBlueDark;
        borderColor =
            enabled ? const Color(0xFFFFC196) : AppColors.surfaceEdge;
        textColor = AppColors.warmCream;
      case PpButtonVariant.secondary:
        topColor = widget.secondaryFill ?? AppColors.surfaceBlue;
        highlightColor = Color.lerp(topColor, Colors.white, 0.08) ?? topColor;
        edgeColor = Color.lerp(topColor, Colors.black, 0.34) ??
            AppColors.surfaceBlueDark;
        borderColor = widget.secondaryBorder ?? AppColors.surfaceEdge;
        textColor = AppColors.warmCream;
    }

    final textStyle = widget.variant == PpButtonVariant.secondary
        ? AppTextStyles.secondaryButton(color: textColor)
        : AppTextStyles.primaryButton(color: textColor);

    final effectiveHeight = widget.height < 48 ? 48.0 : widget.height;
    final hPad = widget.compact ? 12.0 : 16.0;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel ?? widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        onTap: enabled
            ? () {
                AudioService.instance.playTap();
                widget.onPressed?.call();
              }
            : null,
        child: SizedBox(
          height: effectiveHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Matte lower 2.5D depth edge
              if (enabled)
                Positioned.fill(
                  top: depth,
                  child: ClipPath(
                    clipper: ChamferedClipper(chamfer: widget.chamfer),
                    child: ColoredBox(color: edgeColor),
                  ),
                ),
              // Main button face (non-positioned so Stack sizes cleanly in Row)
              AnimatedContainer(
                duration: const Duration(milliseconds: 90),
                curve: Curves.easeOut,
                margin: EdgeInsets.only(
                  top: offsetY,
                  bottom: enabled ? (3.5 - offsetY).clamp(0.0, 3.5) : 0.0,
                ),
                height: effectiveHeight,
                child: ClipPath(
                  clipper: ChamferedClipper(chamfer: widget.chamfer),
                  child: CustomPaint(
                    painter: _ButtonFacetPainter(
                      baseColor: topColor,
                      highlightColor: highlightColor,
                      chamfer: widget.chamfer,
                      borderColor: borderColor,
                      isSecondary: widget.variant == PpButtonVariant.secondary,
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: hPad),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize:
                            widget.compact ? MainAxisSize.min : MainAxisSize.max,
                        children: [
                          if (widget.leadingIcon != null) ...[
                            Icon(widget.leadingIcon, size: 17, color: textColor),
                            const SizedBox(width: 5),
                          ],
                          Flexible(
                            child: Text(
                              widget.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: widget.compact
                                  ? textStyle.copyWith(fontSize: 13)
                                  : textStyle,
                            ),
                          ),
                          if (widget.trailingIcon != null) ...[
                            const SizedBox(width: 4),
                            Icon(
                              widget.trailingIcon,
                              size: 18,
                              color: textColor,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ButtonFacetPainter extends CustomPainter {
  const _ButtonFacetPainter({
    required this.baseColor,
    required this.highlightColor,
    required this.chamfer,
    required this.borderColor,
    required this.isSecondary,
  });

  final Color baseColor;
  final Color highlightColor;
  final double chamfer;
  final Color borderColor;
  final bool isSecondary;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outer = buildChamferedPath(rect, chamfer: chamfer);

    canvas.drawPath(outer, Paint()..color = baseColor);

    // 2 subtle matte geometric facets (no glossy gradient)
    final topFacet = Path()
      ..moveTo(rect.left + chamfer, rect.top)
      ..lineTo(rect.right - chamfer, rect.top)
      ..lineTo(rect.right, rect.top + chamfer)
      ..lineTo(rect.right, rect.height * 0.42)
      ..lineTo(rect.left, rect.height * 0.42)
      ..lineTo(rect.left, rect.top + chamfer)
      ..close();
    canvas.drawPath(
      topFacet,
      Paint()
        ..color = highlightColor.withValues(alpha: isSecondary ? 0.5 : 0.72),
    );

    final cornerFacet = Path()
      ..moveTo(rect.right - chamfer - 18, rect.top)
      ..lineTo(rect.right - chamfer, rect.top)
      ..lineTo(rect.right, rect.top + chamfer)
      ..lineTo(rect.right - 14, rect.top + chamfer + 6)
      ..close();
    canvas.drawPath(
      cornerFacet,
      Paint()..color = Colors.white.withValues(alpha: isSecondary ? 0.08 : 0.24),
    );

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = borderColor;
    canvas.drawPath(
      buildChamferedPath(rect.deflate(0.7), chamfer: (chamfer - 0.5).clamp(0, 99)),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ButtonFacetPainter oldDelegate) =>
      oldDelegate.baseColor != baseColor ||
      oldDelegate.highlightColor != highlightColor ||
      oldDelegate.chamfer != chamfer ||
      oldDelegate.borderColor != borderColor;
}
