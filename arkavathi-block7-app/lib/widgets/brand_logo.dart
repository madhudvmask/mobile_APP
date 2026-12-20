import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Creative custom architectural emblem for Arkavathi Layout 7th Block (BDA, Jakkur):
/// Hexagonal civic crest framing modern plot geometry, sunlit skyline, and Jakkur Lake waves.
class ArkavathiEmblem extends StatelessWidget {
  final double size;
  final Color color;

  const ArkavathiEmblem({
    super.key,
    this.size = 116,
    this.color = AppColors.forest,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ArkavathiCrestPainter(color: color),
      ),
    );
  }
}

class _ArkavathiCrestPainter extends CustomPainter {
  final Color color;
  _ArkavathiCrestPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final r = w * 0.44;

    // Soft ice-blue geometric hexagonal shield
    final hex = Path();
    for (var i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - math.pi / 2;
      final px = cx + r * math.cos(angle);
      final py = cy + r * math.sin(angle);
      if (i == 0) {
        hex.moveTo(px, py);
      } else {
        hex.lineTo(px, py);
      }
    }
    hex.close();

    canvas.drawPath(
      hex,
      Paint()..color = color.withValues(alpha: 0.08),
    );
    canvas.drawPath(
      hex,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022
        ..strokeJoin = StrokeJoin.round,
    );

    // Warm civic amber sun / compass accent above skyline
    canvas.drawCircle(
      Offset(cx + w * 0.14, cy - h * 0.17),
      w * 0.055,
      Paint()..color = AppColors.accentGold,
    );

    // Three clean architectural plot / residence towers representing 7th Block
    final primaryFill = Paint()..color = color;
    final softFill = Paint()..color = AppColors.forestSoft;
    final accentStroke = Paint()
      ..color = Colors.white
      ..strokeWidth = w * 0.014
      ..strokeCap = StrokeCap.round;

    final leftTower = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - w * 0.21, cy - h * 0.04, w * 0.12, h * 0.23),
      Radius.circular(w * 0.025),
    );
    final midTower = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - w * 0.06, cy - h * 0.15, w * 0.13, h * 0.34),
      Radius.circular(w * 0.025),
    );
    final rightTower = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx + w * 0.10, cy + h * 0.01, w * 0.11, h * 0.18),
      Radius.circular(w * 0.025),
    );

    canvas.drawRRect(leftTower, softFill);
    canvas.drawRRect(midTower, primaryFill);
    canvas.drawRRect(rightTower, softFill);

    // Subtle crisp window accents on center tower
    canvas.drawLine(
      Offset(cx - w * 0.025, cy - h * 0.07),
      Offset(cx + w * 0.035, cy - h * 0.07),
      accentStroke,
    );
    canvas.drawLine(
      Offset(cx - w * 0.025, cy - h * 0.01),
      Offset(cx + w * 0.035, cy - h * 0.01),
      accentStroke,
    );

    // Jakkur Lake gentle civic wave ribbons at the base
    final wavePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.024
      ..strokeCap = StrokeCap.round;

    final wave1 = Path()
      ..moveTo(cx - w * 0.26, cy + h * 0.24)
      ..quadraticBezierTo(cx - w * 0.08, cy + h * 0.19, cx + w * 0.08, cy + h * 0.24)
      ..quadraticBezierTo(cx + w * 0.18, cy + h * 0.27, cx + w * 0.26, cy + h * 0.23);
    canvas.drawPath(wave1, wavePaint);

    final wave2 = Path()
      ..moveTo(cx - w * 0.18, cy + h * 0.31)
      ..quadraticBezierTo(cx, cy + h * 0.27, cx + w * 0.18, cy + h * 0.31);
    canvas.drawPath(
      wave2,
      Paint()
        ..color = AppColors.accentGold
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.020
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ArkavathiCrestPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Minimal geometric skyline & wave glyph used on headers, Login, Register, and watermarks.
class ArkavathiCivicGlyph extends StatelessWidget {
  final double size;
  final Color color;
  final bool filled;

  const ArkavathiCivicGlyph({
    super.key,
    this.size = 44,
    this.color = AppColors.forest,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ArkavathiGlyphPainter(color: color, filled: filled),
      ),
    );
  }
}

class _ArkavathiGlyphPainter extends CustomPainter {
  final Color color;
  final bool filled;

  _ArkavathiGlyphPainter({required this.color, required this.filled});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.048
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = filled ? color.withValues(alpha: 0.9) : color.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    // Minimal geometric arch + avenue grid
    final arch = Path()
      ..moveTo(w * 0.16, h * 0.72)
      ..lineTo(w * 0.16, h * 0.42)
      ..arcToPoint(
        Offset(w * 0.84, h * 0.42),
        radius: Radius.circular(w * 0.34),
      )
      ..lineTo(w * 0.84, h * 0.72);
    canvas.drawPath(arch, fill);
    canvas.drawPath(arch, stroke);

    // Three subtle vertical civic pillars
    canvas.drawLine(Offset(cx - w * 0.16, h * 0.72), Offset(cx - w * 0.16, h * 0.44), stroke);
    canvas.drawLine(Offset(cx, h * 0.72), Offset(cx, h * 0.28), stroke);
    canvas.drawLine(Offset(cx + w * 0.16, h * 0.72), Offset(cx + w * 0.16, h * 0.48), stroke);

    // Jakkur Lake wave underline
    final wave = Path()
      ..moveTo(w * 0.14, h * 0.85)
      ..quadraticBezierTo(cx, h * 0.77, w * 0.86, h * 0.85);
    canvas.drawPath(wave, stroke);
  }

  @override
  bool shouldRepaint(covariant _ArkavathiGlyphPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.filled != filled;
}

/// Brand lockup used on Login, Register, and Association screens.
class ArkavathiBrandLockup extends StatelessWidget {
  final String? subtitle;
  final bool filledGlyph;
  final double titleSize;

  const ArkavathiBrandLockup({
    super.key,
    this.subtitle,
    this.filledGlyph = false,
    this.titleSize = 26,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ArkavathiEmblem(
          size: titleSize * 2.0,
          color: AppColors.forest,
        ),
        const SizedBox(height: 10),
        Text(
          'ARKAVATHI',
          style: AppTypography.displayTitle(
            fontSize: titleSize,
            fontWeight: FontWeight.w500,
            color: AppColors.forest,
            letterSpacing: 3.0,
          ),
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 22, height: 1, color: AppColors.accentGold),
            const SizedBox(width: 8),
            Text(
              'CONNECT · BDA',
              style: AppTypography.displayTitle(
                fontSize: titleSize * 0.50,
                fontWeight: FontWeight.w400,
                color: AppColors.forestSoft,
                letterSpacing: 2.6,
              ),
            ),
            const SizedBox(width: 8),
            Container(width: 22, height: 1, color: AppColors.accentGold),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: AppTypography.uiText(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: AppColors.muted,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ],
    );
  }
}

/// Deep civic indigo branded header with subtle architectural watermark on right.
class BrandedHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool showBrandStrip;
  final bool showBack;

  const BrandedHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.showBrandStrip = false,
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.forestHeader, AppColors.forest],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            bottom: -16,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.10,
                child: ArkavathiCivicGlyph(
                  size: showBrandStrip ? 128 : 96,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                showBack ? 8 : 20,
                12,
                16,
                showBrandStrip ? 18 : 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (showBack)
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: AppTypography.displayTitle(
                                fontSize: 22,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                                letterSpacing: -0.2,
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                style: AppTypography.uiText(
                                  fontSize: 12.5,
                                  color: Colors.white.withValues(alpha: 0.78),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                  if (showBrandStrip) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const ArkavathiCivicGlyph(
                          size: 26,
                          color: Color(0xFFBBD3EE),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ARKAVATHI CONNECT',
                              style: AppTypography.displayTitle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                                letterSpacing: 1.4,
                              ),
                            ),
                            Text(
                              'BDA LAYOUT · JAKKUR, BENGALURU',
                              style: AppTypography.uiText(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFFAEC7E6),
                                letterSpacing: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Calm Jakkur Lake ripples & modern civic skyline backdrop for the Splash landing page.
class JakkurHorizonBackdrop extends StatelessWidget {
  final double height;

  const JakkurHorizonBackdrop({super.key, this.height = 175});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(painter: _JakkurHorizonPainter()),
    );
  }
}

class _JakkurHorizonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft geometric skyline silhouette representing Jakkur / North Bengaluru
    final skylinePaint = Paint()..color = const Color(0x161E4273);
    for (final rect in [
      Rect.fromLTWH(w * 0.10, h * 0.36, w * 0.055, h * 0.44),
      Rect.fromLTWH(w * 0.17, h * 0.24, w * 0.06, h * 0.56),
      Rect.fromLTWH(w * 0.25, h * 0.38, w * 0.045, h * 0.42),
      Rect.fromLTWH(w * 0.62, h * 0.28, w * 0.055, h * 0.52),
      Rect.fromLTWH(w * 0.69, h * 0.18, w * 0.065, h * 0.62),
      Rect.fromLTWH(w * 0.77, h * 0.32, w * 0.05, h * 0.48),
      Rect.fromLTWH(w * 0.84, h * 0.40, w * 0.045, h * 0.40),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        skylinePaint,
      );
    }

    // Layered calm blue waves inspired by Jakkur Lake
    final waveBack = Path()
      ..moveTo(0, h * 0.56)
      ..quadraticBezierTo(w * 0.28, h * 0.40, w * 0.56, h * 0.56)
      ..quadraticBezierTo(w * 0.80, h * 0.70, w, h * 0.46)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(waveBack, Paint()..color = const Color(0x223A6EA5));

    final waveMid = Path()
      ..moveTo(0, h * 0.64)
      ..quadraticBezierTo(w * 0.30, h * 0.52, w * 0.58, h * 0.68)
      ..quadraticBezierTo(w * 0.82, h * 0.54, w, h * 0.60)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(waveMid, Paint()..color = const Color(0x361E4273));

    final waveFront = Path()
      ..moveTo(0, h * 0.76)
      ..quadraticBezierTo(w * 0.36, h * 0.88, w * 0.72, h * 0.70)
      ..quadraticBezierTo(w * 0.88, h * 0.63, w, h * 0.70)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(waveFront, Paint()..color = const Color(0x52173054));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Official circular stamp shown at the bottom of circulars and notice details.
class AssociationSeal extends StatelessWidget {
  final double size;

  const AssociationSeal({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: AppColors.forest, width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ArkavathiCivicGlyph(size: size * 0.38, color: AppColors.forest),
          const SizedBox(height: 1),
          Text(
            'ARKAVATHI',
            style: AppTypography.displayTitle(
              fontSize: size * 0.105,
              fontWeight: FontWeight.w600,
              color: AppColors.forest,
              letterSpacing: 0.3,
            ),
          ),
          Text(
            'CONNECT',
            style: AppTypography.uiText(
              fontSize: size * 0.095,
              fontWeight: FontWeight.w500,
              color: AppColors.accentGold,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
