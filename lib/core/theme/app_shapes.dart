import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// Soft Angular chamfered geometry primitives (Handoff V2.1 Section 5).
/// Exact chamfer values are tuned to component scale and remain PENDING final review.
abstract final class AppShapes {
  static const double cardChamfer = 24;
  static const double buttonChamfer = 10;
  static const double utilityChamfer = 8;
  static const double navChamfer = 18;
  static const double panelChamfer = 14;
  static const double iconChamfer = 10;
}

/// Builds a chamfered octagonal path (diagonal cut on all four corners).
Path buildChamferedPath(
  Rect rect, {
  required double chamfer,
}) {
  final maxC = math.min(rect.width, rect.height) * 0.45;
  final c = chamfer.clamp(0.0, maxC);
  return Path()
    ..moveTo(rect.left + c, rect.top)
    ..lineTo(rect.right - c, rect.top)
    ..lineTo(rect.right, rect.top + c)
    ..lineTo(rect.right, rect.bottom - c)
    ..lineTo(rect.right - c, rect.bottom)
    ..lineTo(rect.left + c, rect.bottom)
    ..lineTo(rect.left, rect.bottom - c)
    ..lineTo(rect.left, rect.top + c)
    ..close();
}

/// Reusable chamfered rectangle [ShapeBorder] for InkWell, Container, and borders.
class ChamferedShapeBorder extends OutlinedBorder {
  const ChamferedShapeBorder({
    required this.chamfer,
    super.side = BorderSide.none,
  });

  final double chamfer;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  ShapeBorder scale(double t) => ChamferedShapeBorder(
        chamfer: chamfer * t,
        side: side.scale(t),
      );

  @override
  OutlinedBorder copyWith({BorderSide? side, double? chamfer}) {
    return ChamferedShapeBorder(
      chamfer: chamfer ?? this.chamfer,
      side: side ?? this.side,
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    final inset = side.width;
    return buildChamferedPath(
      rect.deflate(inset),
      chamfer: math.max(0.0, chamfer - inset * 0.65),
    );
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return buildChamferedPath(rect, chamfer: chamfer);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width <= 0) return;
    final paint = side.toPaint()..isAntiAlias = true;
    final path = buildChamferedPath(
      rect.deflate(side.width * 0.5),
      chamfer: math.max(0.0, chamfer - side.width * 0.35),
    );
    canvas.drawPath(path, paint);
  }
}

/// Clipper producing a Soft Angular chamfered silhouette.
class ChamferedClipper extends CustomClipper<Path> {
  const ChamferedClipper({required this.chamfer});

  final double chamfer;

  @override
  Path getClip(Size size) => buildChamferedPath(Offset.zero & size, chamfer: chamfer);

  @override
  bool shouldReclip(covariant ChamferedClipper oldClipper) =>
      oldClipper.chamfer != chamfer;
}
