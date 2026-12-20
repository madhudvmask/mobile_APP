import 'package:material_ui/material_ui.dart';
import '../data/mock_data.dart';
import '../models/notice.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';

class NoticeDetailScreen extends StatelessWidget {
  final Notice notice;

  const NoticeDetailScreen({super.key, required this.notice});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.forest,
        centerTitle: true,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.forest),
        title: Text(
          'Notice',
          style: AppTypography.uiText(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.forest,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pill badge (Meeting / Announcement)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.chipBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    notice.isMeeting
                        ? Icons.groups_rounded
                        : Icons.campaign_rounded,
                    size: 16,
                    color: AppColors.forest,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    notice.isMeeting ? 'Meeting' : 'Notice',
                    style: AppTypography.uiText(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Large bold forest-green title matching mockup
            Text(
              notice.title,
              style: AppTypography.uiText(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.forest,
                height: 1.18,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 14),

            // Date row
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: AppColors.forest,
                ),
                const SizedBox(width: 8),
                Text(
                  notice.date,
                  style: AppTypography.uiText(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
                if (notice.location != null) ...[
                  const SizedBox(width: 14),
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: AppColors.forest,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    notice.location!,
                    style: AppTypography.uiText(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
            const Divider(height: 36, color: AppColors.border),

            // Readable notice body
            Text(
              notice.body,
              style: AppTypography.uiText(
                fontSize: 16,
                height: 1.65,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 36),
            const Divider(color: AppColors.border),
            const SizedBox(height: 18),

            // Official Arkavathi 7th Block stamp at bottom
            Row(
              children: [
                const AssociationSeal(size: 56),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LayoutMeta.shortName,
                      style: AppTypography.uiText(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.forest,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Layout Welfare Association',
                      style: AppTypography.uiText(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
