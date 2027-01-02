import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_text_styles.dart';

class PpNavDestination {
  const PpNavDestination({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;
}

/// Dimensional Soft Angular floating bottom navigation panel
/// (Handoff V2.1 Section 7.4: simple geometric icons, 1 active tab, Action Gold / Muted Blue).
class PpBottomNavigation extends StatelessWidget {
  const PpBottomNavigation({
    super.key,
    required this.items,
  });

  final List<PpNavDestination> items;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
        child: CustomPaint(
          painter: const _FloatingNavPainter(),
          child: SizedBox(
            height: 66,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: items.map((item) {
                  return Expanded(
                    child: _PpNavItemTile(item: item),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PpNavItemTile extends StatelessWidget {
  const _PpNavItemTile({required this.item});

  final PpNavDestination item;

  @override
  Widget build(BuildContext context) {
    final active = item.isActive;
    final fg = active ? AppColors.actionGoldText : AppColors.mutedBlue;

    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      child: InkWell(
        onTap: item.onTap,
        customBorder: const ChamferedShapeBorder(
          chamfer: AppShapes.utilityChamfer,
        ),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: active
                ? const ShapeDecoration(
                    color: AppColors.actionGold,
                    shape: ChamferedShapeBorder(
                      chamfer: AppShapes.utilityChamfer,
                      side: BorderSide(
                        color: AppColors.actionGoldLight,
                        width: 1.2,
                      ),
                    ),
                    shadows: [
                      BoxShadow(
                        color: AppColors.goldDepth,
                        offset: Offset(0, 2.5),
                        blurRadius: 0,
                      ),
                    ],
                  )
                : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(item.icon, size: 22, color: fg),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.navLabel(
                    color: fg,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingNavPainter extends CustomPainter {
  const _FloatingNavPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    const c = AppShapes.navChamfer;

    // Subtle matte floating depth
    canvas.drawPath(
      buildChamferedPath(rect.shift(const Offset(0, 4)), chamfer: c),
      Paint()..color = AppColors.deepNavy.withValues(alpha: 0.72),
    );

    final main = buildChamferedPath(rect, chamfer: c);
    canvas.drawPath(main, Paint()..color = AppColors.surfaceBlue);

    // Subtle top highlight band (2 tones max, matte)
    canvas.save();
    canvas.clipPath(main);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, 6),
      Paint()..color = AppColors.surfaceBlueLight.withValues(alpha: 0.55),
    );
    canvas.restore();

    canvas.drawPath(
      buildChamferedPath(rect.deflate(0.8), chamfer: c - 0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = AppColors.surfaceEdge,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
