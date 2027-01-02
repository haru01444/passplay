import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';

enum PpSurfaceLevel { primary, secondary, floating }

/// Reusable Soft Angular chamfered panel supporting Primary, Secondary,
/// and Floating surface levels with subtle corner facets (Handoff V2.1 Section 7.5).
class PpPanel extends StatelessWidget {
  const PpPanel({
    super.key,
    required this.child,
    this.level = PpSurfaceLevel.secondary,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.chamfer = AppShapes.panelChamfer,
    this.showCornerFacets = true,
  });

  final Widget child;
  final PpSurfaceLevel level;
  final EdgeInsetsGeometry padding;
  final double chamfer;
  final bool showCornerFacets;

  @override
  Widget build(BuildContext context) {
    final Color fill;
    final Color border;
    final Color depth;

    switch (level) {
      case PpSurfaceLevel.primary:
        fill = AppColors.surfaceBlue;
        border = AppColors.brandCyan.withValues(alpha: 0.45);
        depth = AppColors.deepNavy;
      case PpSurfaceLevel.secondary:
        fill = AppColors.surfaceBlue.withValues(alpha: 0.92);
        border = AppColors.surfaceEdge.withValues(alpha: 0.85);
        depth = AppColors.deepNavy.withValues(alpha: 0.72);
      case PpSurfaceLevel.floating:
        fill = AppColors.surfaceBlue;
        border = AppColors.surfaceEdge;
        depth = AppColors.deepNavy;
    }

    return CustomPaint(
      painter: _PpPanelPainter(
        fill: fill,
        border: border,
        depth: depth,
        chamfer: chamfer,
        showCornerFacets: showCornerFacets,
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

class _PpPanelPainter extends CustomPainter {
  const _PpPanelPainter({
    required this.fill,
    required this.border,
    required this.depth,
    required this.chamfer,
    required this.showCornerFacets,
  });

  final Color fill;
  final Color border;
  final Color depth;
  final double chamfer;
  final bool showCornerFacets;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Matte controlled depth
    final shadowPath =
        buildChamferedPath(rect.shift(const Offset(0, 3)), chamfer: chamfer);
    canvas.drawPath(shadowPath, Paint()..color = depth.withValues(alpha: 0.55));

    final mainPath = buildChamferedPath(rect, chamfer: chamfer);
    canvas.drawPath(mainPath, Paint()..color = fill);

    if (showCornerFacets) {
      final tlFacet = Path()
        ..moveTo(rect.left + chamfer, rect.top)
        ..lineTo(rect.left + chamfer + 26, rect.top)
        ..lineTo(rect.left + 8, rect.top + chamfer + 12)
        ..lineTo(rect.left, rect.top + chamfer)
        ..close();
      canvas.drawPath(
        tlFacet,
        Paint()..color = AppColors.surfaceBlueLight.withValues(alpha: 0.55),
      );

      final brFacet = Path()
        ..moveTo(rect.right - chamfer, rect.bottom)
        ..lineTo(rect.right - chamfer - 22, rect.bottom)
        ..lineTo(rect.right - 6, rect.bottom - chamfer - 10)
        ..lineTo(rect.right, rect.bottom - chamfer)
        ..close();
      canvas.drawPath(
        brFacet,
        Paint()..color = AppColors.deepNavy.withValues(alpha: 0.42),
      );
    }

    canvas.drawPath(
      buildChamferedPath(
        rect.deflate(0.75),
        chamfer: (chamfer - 0.5).clamp(0, 99),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = border,
    );
  }

  @override
  bool shouldRepaint(covariant _PpPanelPainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.border != border ||
      oldDelegate.depth != depth ||
      oldDelegate.chamfer != chamfer ||
      oldDelegate.showCornerFacets != showCornerFacets;
}
