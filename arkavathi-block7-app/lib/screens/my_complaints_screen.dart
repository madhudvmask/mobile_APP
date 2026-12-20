import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/complaint_provider.dart';
import '../services/civic_portal_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';
import 'register_complaint_screen.dart';

class MyComplaintsScreen extends StatelessWidget {
  final bool showBack;

  const MyComplaintsScreen({super.key, this.showBack = true});

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final complaints = context.watch<ComplaintProvider>().complaints;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: showBack,
        title: const Text('Civic Issues'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.forest,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const RegisterComplaintScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Report issue'),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<ComplaintProvider>().loadMyComplaints(
              token: context.read<AuthProvider>().token,
            ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
          children: [
            // BDA / Official Government Portal Escalation Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.forestHeader, AppColors.forestSoft],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.account_balance_outlined,
                          color: Colors.white,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Raise on Official BDA Website',
                              style: AppTypography.displayTitle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Since Arkavathi is a BDA layout, file civic issues directly on the official BDA or ward portal.',
                              style: AppTypography.uiText(
                                fontSize: 11.5,
                                color: Colors.white.withValues(alpha: 0.86),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => CivicPortalHelper.openPortal(
                            context,
                            portal: CivicPortalHelper.bdaPortal,
                          ),
                          icon: const Icon(Icons.open_in_new_rounded, size: 15),
                          label: const Text('BDA Website'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.forestHeader,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            textStyle: AppTypography.uiText(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              CivicPortalHelper.showPortalsSheet(context),
                          icon: const Icon(Icons.public_rounded, size: 15),
                          label: const Text('BBMP / BWSSB'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.55),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            textStyle: AppTypography.uiText(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Opens external govt portal · Private community app, not affiliated with BDA/BBMP.',
                    style: AppTypography.uiText(
                      fontSize: 10,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (complaints.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text(
                    'No complaints submitted to the association yet.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
              )
            else
              for (final item in complaints)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '#${item.id} · ${item.category}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.forest,
                                ),
                              ),
                              StatusBadge(
                                label: item.status,
                                isPositive: item.status == 'Resolved',
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item.subject,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.description,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: AppColors.muted,
                            ),
                          ),
                          if (item.adminRemark.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.chipBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Association reply: ${item.adminRemark}',
                                style: AppTypography.uiText(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.forest,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Site ${item.siteNo} · ${_formatDate(item.createdAt)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () =>
                                    CivicPortalHelper.showPortalsSheet(
                                  context,
                                  complaint: item,
                                ),
                                icon: const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 14,
                                ),
                                label: const Text('File on BDA'),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.forest,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  textStyle: AppTypography.uiText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
