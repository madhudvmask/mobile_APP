import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/community_models.dart';
import '../providers/auth_provider.dart';
import '../providers/layout_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_carousel.dart';
import '../widgets/report_content_dialog.dart';

class CommunityItemDetailScreen extends StatelessWidget {
  final CommunityItem item;

  const CommunityItemDetailScreen({super.key, required this.item});

  Future<void> _callPhone(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: digits);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWhatsApp(CommunityItem it) async {
    final digits = it.contactPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;
    final phone = digits.length == 10 ? '91$digits' : digits;
    final msg =
        'Namaste ${it.ownerName}, I saw your "${it.title}" (${it.price}) on the Arkavathi Connect Buy & Sell board (Site ${it.siteNo}). Is it still available?';
    final uri = Uri.parse(
      'https://wa.me/$phone?text=${Uri.encodeComponent(msg)}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final layout = context.watch<LayoutProvider>();
    final auth = context.watch<AuthProvider>();
    final mySite = (auth.resident?.siteNo ?? '').toUpperCase();

    final current = layout.communityItems.firstWhere(
      (x) => x.id == item.id,
      orElse: () => item,
    );
    final isMine = mySite.isNotEmpty && current.siteNo.toUpperCase() == mySite;

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        title: Text(current.category),
        actions: [
          if (!isMine)
            IconButton(
              tooltip: 'Report item',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => showReportContentDialog(
                context,
                contentType: 'community_item',
                contentId: current.id,
                contentTitle: current.title,
              ),
            ),
        ],
      ),
      bottomNavigationBar: (!current.isSold && current.contactPhone.isNotEmpty)
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _callPhone(current.contactPhone),
                        icon: const Icon(Icons.call_rounded, size: 18),
                        label: const Text('Call Neighbor'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _openWhatsApp(current),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1F7A3E),
                        ),
                        icon: const Icon(Icons.chat_rounded, size: 18),
                        label: const Text('WhatsApp'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Swipeable photo carousel + thumbnails + zoom
            PhotoCarousel(
              photoUrls: current.galleryPhotos,
              height: 270,
              showThumbnails: true,
              emptyIcon: Icons.storefront_outlined,
              emptyLabel: 'No item photos uploaded',
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _ItemBadge(
                        text: current.category,
                        bg: AppColors.paidBg,
                        fg: AppColors.forest,
                      ),
                      _ItemBadge(
                        text: current.condition,
                        bg: Colors.white,
                        fg: AppColors.ink,
                        bordered: true,
                      ),
                      _ItemBadge(
                        text: current.isSold ? 'Sold' : 'Available',
                        bg: current.isSold ? AppColors.dueBg : AppColors.paidBg,
                        fg: current.isSold
                            ? AppColors.dueText
                            : AppColors.paidText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Text(
                    current.title,
                    style: AppTypography.uiText(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      height: 1.25,
                    ),
                  ),
                  if (current.price.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: current.isFree
                            ? AppColors.paidBg
                            : const Color(0xFFFFF4E0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        current.price,
                        style: AppTypography.uiText(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: current.isFree
                              ? AppColors.paidText
                              : const Color(0xFF9A5B00),
                        ),
                      ),
                    ),
                  ],

                  // Description
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: AppDecorations.softCard(radius: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'About this item',
                          style: AppTypography.uiText(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.forest,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          current.description,
                          style: AppTypography.uiText(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 17,
                              color: AppColors.forest,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Pickup from Site ${current.siteNo}, Arkavathi Layout',
                                style: AppTypography.uiText(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Neighbor card
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: AppDecorations.softCard(radius: 16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.paidBg,
                          child: Text(
                            current.siteNo,
                            style: AppTypography.uiText(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.forest,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                current.ownerName,
                                style: AppTypography.uiText(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Arkavathi Neighbor · Site ${current.siteNo}',
                                style: AppTypography.uiText(
                                  fontSize: 12.5,
                                  color: AppColors.forest,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (current.contactPhone.isNotEmpty)
                                Text(
                                  current.contactPhone,
                                  style: AppTypography.uiText(
                                    fontSize: 12.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Owner management controls
                  if (isMine) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await layout.setCommunityItemStatus(
                                current.id,
                                current.isSold ? 'Available' : 'Sold',
                                auth.token,
                              );
                            },
                            icon: Icon(
                              current.isSold
                                  ? Icons.refresh_rounded
                                  : Icons.check_circle_outline,
                              size: 18,
                            ),
                            label: Text(
                              current.isSold ? 'Re-open' : 'Mark Sold',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final nav = Navigator.of(context);
                              await layout.deleteCommunityItem(
                                current.id,
                                auth.token,
                              );
                              nav.pop();
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              side: const BorderSide(color: AppColors.danger),
                            ),
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const Text('Remove'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemBadge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final bool bordered;

  const _ItemBadge({
    required this.text,
    required this.bg,
    required this.fg,
    this.bordered = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: bordered ? Border.all(color: AppColors.border) : null,
      ),
      child: Text(
        text,
        style: AppTypography.uiText(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
