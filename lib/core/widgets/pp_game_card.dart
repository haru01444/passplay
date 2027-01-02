import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';

/// Shared Option B (Balanced Facet) Game Card Frame (Handoff V2.1 Section 18).
/// Global Soft Angular geometry; colors are injected via [GameCardFrameTheme].
class PpGameCardFrame extends StatelessWidget {
  const PpGameCardFrame({
    super.key,
    required this.frameTheme,
    required this.child,
    this.chamfer = AppShapes.cardChamfer,
    this.frameThickness = 7.5,
  });

  final GameCardFrameTheme frameTheme;
  final Widget child;
  final double chamfer;
  final double frameThickness;

  @override
  Widget build(BuildContext context) {
    final innerChamfer = (chamfer - frameThickness * 0.65).clamp(8.0, 48.0);
    return CustomPaint(
      painter: _BalancedFacetFramePainter(
        frameTheme: frameTheme,
        chamfer: chamfer,
        frameThickness: frameThickness,
      ),
      child: Padding(
        padding: EdgeInsets.all(frameThickness),
        child: ClipPath(
          clipper: ChamferedClipper(chamfer: innerChamfer),
          child: child,
        ),
      ),
    );
  }
}

class _BalancedFacetFramePainter extends CustomPainter {
  const _BalancedFacetFramePainter({
    required this.frameTheme,
    required this.chamfer,
    required this.frameThickness,
  });

  final GameCardFrameTheme frameTheme;
  final double chamfer;
  final double frameThickness;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Matte controlled drop depth (no heavy glow)
    final depthPath = buildChamferedPath(
      rect.shift(const Offset(0, 6)),
      chamfer: chamfer,
    );
    canvas.drawPath(
      depthPath,
      Paint()..color = AppColors.deepNavy.withValues(alpha: 0.72),
    );

    // 2. Main chamfered frame body
    final outerPath = buildChamferedPath(rect, chamfer: chamfer);
    canvas.drawPath(outerPath, Paint()..color = frameTheme.frameBase);

    canvas.save();
    canvas.clipPath(outerPath);

    // 3. Subtle edge bevel band (matte 2.5D depth)
    final bottomShade = Path()
      ..moveTo(rect.left, rect.bottom * 0.62)
      ..lineTo(rect.right, rect.bottom * 0.56)
      ..lineTo(rect.right, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..close();
    canvas.drawPath(
      bottomShade,
      Paint()..color = frameTheme.innerShade.withValues(alpha: 0.24),
    );

    // 4. Balanced corner facets (top-left & bottom-right primary accents)
    const accentSpan = 54.0;
    const accentThick = 16.0;

    // Top-left facet (warm orange + light facet highlight for UNDERCOVER)
    final tlOuter = Path()
      ..moveTo(rect.left, rect.top + chamfer + accentSpan * 0.55)
      ..lineTo(rect.left, rect.top + chamfer)
      ..lineTo(rect.left + chamfer, rect.top)
      ..lineTo(rect.left + chamfer + accentSpan * 0.65, rect.top)
      ..lineTo(rect.left + chamfer + accentSpan * 0.35, rect.top + accentThick)
      ..lineTo(rect.left + accentThick, rect.top + chamfer + accentSpan * 0.25)
      ..close();
    canvas.drawPath(tlOuter, Paint()..color = frameTheme.frameAccent);

    final tlHighlight = Path()
      ..moveTo(rect.left, rect.top + chamfer + accentSpan * 0.25)
      ..lineTo(rect.left, rect.top + chamfer)
      ..lineTo(rect.left + chamfer, rect.top)
      ..lineTo(rect.left + chamfer + accentSpan * 0.38, rect.top)
      ..lineTo(rect.left + chamfer + 6, rect.top + 8)
      ..lineTo(rect.left + 8, rect.top + chamfer + 6)
      ..close();
    canvas.drawPath(tlHighlight, Paint()..color = frameTheme.facetHighlight);

    // Bottom-right facet
    final brOuter = Path()
      ..moveTo(rect.right, rect.bottom - chamfer - accentSpan * 0.55)
      ..lineTo(rect.right, rect.bottom - chamfer)
      ..lineTo(rect.right - chamfer, rect.bottom)
      ..lineTo(rect.right - chamfer - accentSpan * 0.65, rect.bottom)
      ..lineTo(
        rect.right - chamfer - accentSpan * 0.35,
        rect.bottom - accentThick,
      )
      ..lineTo(
        rect.right - accentThick,
        rect.bottom - chamfer - accentSpan * 0.25,
      )
      ..close();
    canvas.drawPath(brOuter, Paint()..color = frameTheme.frameAccent);

    final brHighlight = Path()
      ..moveTo(rect.right, rect.bottom - chamfer - accentSpan * 0.25)
      ..lineTo(rect.right, rect.bottom - chamfer)
      ..lineTo(rect.right - chamfer, rect.bottom)
      ..lineTo(rect.right - chamfer - accentSpan * 0.38, rect.bottom)
      ..lineTo(rect.right - chamfer - 6, rect.bottom - 8)
      ..lineTo(rect.right - 8, rect.bottom - chamfer - 6)
      ..close();
    canvas.drawPath(brHighlight, Paint()..color = frameTheme.facetHighlight);

    // Subtle secondary facet ticks on opposite corners (keeps symmetry balanced)
    final trTick = Path()
      ..moveTo(rect.right - chamfer - 22, rect.top)
      ..lineTo(rect.right - chamfer, rect.top)
      ..lineTo(rect.right, rect.top + chamfer)
      ..lineTo(rect.right, rect.top + chamfer + 20)
      ..lineTo(rect.right - 8, rect.top + chamfer + 8)
      ..lineTo(rect.right - chamfer - 8, rect.top + 8)
      ..close();
    canvas.drawPath(
      trTick,
      Paint()..color = frameTheme.frameAccent.withValues(alpha: 0.72),
    );

    final blTick = Path()
      ..moveTo(rect.left + chamfer + 22, rect.bottom)
      ..lineTo(rect.left + chamfer, rect.bottom)
      ..lineTo(rect.left, rect.bottom - chamfer)
      ..lineTo(rect.left, rect.bottom - chamfer - 20)
      ..lineTo(rect.left + 8, rect.bottom - chamfer - 8)
      ..lineTo(rect.left + chamfer + 8, rect.bottom - 8)
      ..close();
    canvas.drawPath(
      blTick,
      Paint()..color = frameTheme.frameAccent.withValues(alpha: 0.72),
    );

    canvas.restore();

    // 5. Crisp thin outer rim
    canvas.drawPath(
      buildChamferedPath(
        rect.deflate(0.9),
        chamfer: (chamfer - 0.5).clamp(0, 99),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = frameTheme.innerShade.withValues(alpha: 0.75),
    );

    // 6. Crisp inner artwork lip
    final innerRect = rect.deflate(frameThickness - 0.5);
    final innerChamfer = (chamfer - frameThickness * 0.65).clamp(8.0, 48.0);
    canvas.drawPath(
      buildChamferedPath(innerRect, chamfer: innerChamfer),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = frameTheme.innerShade.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(covariant _BalancedFacetFramePainter oldDelegate) =>
      oldDelegate.frameTheme.frameBase != frameTheme.frameBase ||
      oldDelegate.frameTheme.frameAccent != frameTheme.frameAccent ||
      oldDelegate.chamfer != chamfer ||
      oldDelegate.frameThickness != frameThickness;
}
