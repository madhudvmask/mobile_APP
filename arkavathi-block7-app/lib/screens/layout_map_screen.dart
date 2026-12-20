import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/mock_data.dart';
import '../providers/layout_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

/// Arkavathi Layout 7th Block (BDA, Jakkur) Map screen.
/// Shows an admin-uploaded official BDA plan if available, or a clean schematic
/// Block 7 Jakkur orientation map + 1-tap Google Maps navigation.
class LayoutMapScreen extends StatelessWidget {
  const LayoutMapScreen({super.key});

  Future<void> _openGoogleMaps() async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=Arkavathi+Layout+Jakkur+Bengaluru',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final mapUrl =
        context.watch<LayoutProvider>().settings['layoutMapUrl'] ?? '';
    final resolvedMapUrl = ApiService.resolveImageUrl(mapUrl);

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(title: const Text('Layout Map')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: AppColors.chipBg,
            child: Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 16, color: AppColors.forest),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${LayoutMeta.shortName} · ${LayoutMeta.locationShort} (pinch to zoom)',
                    style: AppTypography.uiText(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.forest,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: InteractiveViewer(
              minScale: 0.85,
              maxScale: 4.0,
              child: Center(
                child: resolvedMapUrl.isNotEmpty && !ApiService.disableNetwork
                    ? Image.network(
                        resolvedMapUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const _ArkavathiSchematicMap(),
                      )
                    : const _ArkavathiSchematicMap(),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _openGoogleMaps,
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('Open Arkavathi Layout in Google Maps'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArkavathiSchematicMap extends StatelessWidget {
  const _ArkavathiSchematicMap();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(18),
      decoration: AppDecorations.softCard(radius: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.explore_outlined, size: 18, color: AppColors.forest),
              const SizedBox(width: 8),
              Text(
                'Arkavathi Layout (BDA, North Bengaluru)',
                style: AppTypography.displayTitle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.forest,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 1.15,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF1F6FD),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.sageLight),
              ),
              child: CustomPaint(painter: _Block7MapPainter()),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: const [
              _LegendDot(color: AppColors.forest, label: 'Main & Cross Roads'),
              _LegendDot(color: Color(0xFF4A90D9), label: 'Jakkur Lake Side'),
              _LegendDot(color: AppColors.paidText, label: 'Layout Civic Park'),
              _LegendDot(color: AppColors.accentGold, label: 'BDA Site Blocks'),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTypography.uiText(fontSize: 11, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _Block7MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Jakkur Lake blue corner zone (South-West indicator)
    final lake = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.24, h * 0.72, w * 0.34, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(lake, Paint()..color = const Color(0x444A90D9));

    // Civic Park green patch (center)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.40, h * 0.36, w * 0.22, h * 0.20),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0x330E6B58),
    );

    // BDA Site Plot Grids
    final plotPaint = Paint()..color = const Color(0x26C98A2E);
    final plotBorder = Paint()
      ..color = const Color(0x66C98A2E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final blocks = [
      Rect.fromLTWH(w * 0.12, h * 0.14, w * 0.22, h * 0.16),
      Rect.fromLTWH(w * 0.40, h * 0.14, w * 0.22, h * 0.16),
      Rect.fromLTWH(w * 0.68, h * 0.14, w * 0.20, h * 0.16),
      Rect.fromLTWH(w * 0.12, h * 0.36, w * 0.22, h * 0.20),
      Rect.fromLTWH(w * 0.68, h * 0.36, w * 0.20, h * 0.20),
      Rect.fromLTWH(w * 0.40, h * 0.63, w * 0.22, h * 0.18),
      Rect.fromLTWH(w * 0.68, h * 0.63, w * 0.20, h * 0.18),
    ];
    for (final b in blocks) {
      final rr = RRect.fromRectAndRadius(b, const Radius.circular(6));
      canvas.drawRRect(rr, plotPaint);
      canvas.drawRRect(rr, plotBorder);
    }

    // Main & Cross Roads (Jakkur Main Rd + 1st–8th Main)
    final mainRoad = Paint()
      ..color = AppColors.forest.withValues(alpha: 0.72)
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;
    final crossRoad = Paint()
      ..color = AppColors.forestSoft.withValues(alpha: 0.55)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(w * 0.08, h * 0.09), Offset(w * 0.92, h * 0.09), mainRoad);
    canvas.drawLine(Offset(w * 0.08, h * 0.33), Offset(w * 0.92, h * 0.33), crossRoad);
    canvas.drawLine(Offset(w * 0.08, h * 0.59), Offset(w * 0.92, h * 0.59), crossRoad);
    canvas.drawLine(Offset(w * 0.37, h * 0.09), Offset(w * 0.37, h * 0.88), crossRoad);
    canvas.drawLine(Offset(w * 0.65, h * 0.09), Offset(w * 0.65, h * 0.88), crossRoad);

    void label(String text, Offset pos, Color color, {double size = 9.5}) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: AppTypography.uiFamily,
            fontSize: size,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos);
    }

    label('Jakkur Aerodrome / Main Rd →', Offset(w * 0.10, h * 0.025), AppColors.forest);
    label('Civic Park', Offset(w * 0.43, h * 0.44), AppColors.paidText);
    label('1st–4th Main', Offset(w * 0.14, h * 0.20), AppColors.ink);
    label('5th–8th Main', Offset(w * 0.69, h * 0.44), AppColors.ink);
    label('Jakkur Lake', Offset(w * 0.04, h * 0.87), AppColors.forestSoft);
    label('N ↑', Offset(w * 0.88, h * 0.02), AppColors.accentGold, size: 10.5);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
