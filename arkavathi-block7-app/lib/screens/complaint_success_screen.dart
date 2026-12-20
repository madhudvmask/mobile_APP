import 'package:material_ui/material_ui.dart';
import '../data/mock_data.dart';
import '../models/complaint.dart';
import '../services/civic_portal_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import 'my_complaints_screen.dart';

/// Exact Complaint submitted screen matching approved PDF 14-complaint-success.
class ComplaintSuccessScreen extends StatelessWidget {
  final Complaint complaint;

  const ComplaintSuccessScreen({super.key, required this.complaint});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with Arkavathi glyph + title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  const ArkavathiCivicGlyph(
                    size: 28,
                    color: AppColors.forest,
                    filled: true,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    LayoutMeta.shortName,
                    style: AppTypography.uiText(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Spacer(),
                    Container(
                      width: 108,
                      height: 108,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE7F5EC),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 58,
                        color: Color(0xFF28A756),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Complaint submitted',
                      style: AppTypography.uiText(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Your complaint was sent to\nthe association.',
                      textAlign: TextAlign.center,
                      style: AppTypography.uiText(
                        fontSize: 15,
                        height: 1.5,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text.rich(
                      TextSpan(
                        text: 'Ref ',
                        style: AppTypography.uiText(
                          fontSize: 15,
                          color: AppColors.muted,
                        ),
                        children: [
                          TextSpan(
                            text: '#${complaint.id}',
                            style: AppTypography.uiText(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.forest,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppColors.chipBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.forest.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Need BDA / Government Action?',
                            style: AppTypography.uiText(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.forest,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Copy your complaint details and submit directly on the official BDA or civic website.',
                            textAlign: TextAlign.center,
                            style: AppTypography.uiText(
                              fontSize: 12,
                              color: AppColors.muted,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  CivicPortalHelper.showPortalsSheet(
                                context,
                                complaint: complaint,
                              ),
                              icon: const Icon(
                                Icons.open_in_new_rounded,
                                size: 17,
                              ),
                              label: const Text(
                                'Copy & Raise on BDA Website',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => const MyComplaintsScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.description_outlined, size: 19),
                      label: const Text('View my complaints'),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      },
                      icon: const Icon(Icons.home_rounded, size: 19),
                      label: const Text('Back to Home'),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
