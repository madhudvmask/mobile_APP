import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/notice.dart';
import '../providers/auth_provider.dart';
import '../providers/layout_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import 'notice_detail_screen.dart';

class NoticesScreen extends StatelessWidget {
  const NoticesScreen({super.key});

  IconData _iconFor(NoticeCategory category) {
    switch (category) {
      case NoticeCategory.meeting:
        return Icons.groups_outlined;
      case NoticeCategory.maintenance:
        return Icons.account_balance_wallet_outlined;
      case NoticeCategory.roads:
        return Icons.construction_rounded;
      case NoticeCategory.general:
        return Icons.campaign_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final notices = context.watch<LayoutProvider>().notices;
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      body: Column(
        children: [
          const BrandedHeader(
            title: 'Notices',
            showBrandStrip: true,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => context
                  .read<LayoutProvider>()
                  .refresh(token: context.read<AuthProvider>().token),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                itemCount: notices.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final notice = notices[index];
                return Container(
                  decoration: AppDecorations.softCard(radius: 18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => NoticeDetailScreen(notice: notice),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: const BoxDecoration(
                                  color: AppColors.chipBg,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _iconFor(notice.category),
                                  color: AppColors.forest,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      notice.title,
                                      style: AppTypography.uiText(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      notice.summary,
                                      style: AppTypography.uiText(
                                        fontSize: 13,
                                        height: 1.4,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                    if (notice.location != null) ...[
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on_outlined,
                                            size: 14,
                                            color: AppColors.muted,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            notice.location!,
                                            style: AppTypography.uiText(
                                              fontSize: 12.5,
                                              color: AppColors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.only(top: 10),
                                child: Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.forest,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 15,
                                color: AppColors.forest,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                notice.date,
                                style: AppTypography.uiText(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.forestSoft,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            ),
          ),
        ],
      ),
    );
  }
}
