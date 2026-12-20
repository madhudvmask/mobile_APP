import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/community_models.dart';
import '../providers/auth_provider.dart';
import '../providers/layout_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_carousel.dart';
import '../widgets/report_content_dialog.dart';

class PropertyDetailScreen extends StatelessWidget {
  final PropertyListing listing;

  const PropertyDetailScreen({super.key, required this.listing});

  Future<void> _callPhone(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: digits);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWhatsApp(PropertyListing item) async {
    final digits = item.contactPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;
    final phone = digits.length == 10 ? '91$digits' : digits;
    final msg =
        'Namaste ${item.ownerName}, I saw your ${item.listingType} listing "${item.title}" (Site ${item.siteNo}) on Arkavathi Connect. Is it still available?';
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

    // Stay reactive if owner marks Sold/Rented from here
    final item = layout.propertyListings.firstWhere(
      (l) => l.id == listing.id,
      orElse: () => listing,
    );
    final isMine = mySite.isNotEmpty && item.siteNo.toUpperCase() == mySite;

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        title: Text(item.listingType),
        actions: [
          if (!isMine)
            IconButton(
              tooltip: 'Report listing',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => showReportContentDialog(
                context,
                contentType: 'property_listing',
                contentId: item.id,
                contentTitle: item.title,
              ),
            ),
        ],
      ),
      bottomNavigationBar: (!item.isClosed && item.contactPhone.isNotEmpty)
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
                        onPressed: () => _callPhone(item.contactPhone),
                        icon: const Icon(Icons.call_rounded, size: 18),
                        label: const Text('Call Owner'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _openWhatsApp(item),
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
            // Multi-image swipeable carousel + thumbnail selector + zoom
            PhotoCarousel(
              photoUrls: item.galleryPhotos,
              height: 270,
              showThumbnails: true,
              emptyIcon: Icons.home_work_outlined,
              emptyLabel: 'No property photos uploaded',
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Badges row
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _DetailPill(
                        text: item.listingType,
                        bg: item.isForSale
                            ? const Color(0xFFFFF4E0)
                            : AppColors.paidBg,
                        fg: item.isForSale
                            ? const Color(0xFF9A5B00)
                            : AppColors.paidText,
                      ),
                      _DetailPill(
                        text: item.propertyType,
                        bg: Colors.white,
                        fg: AppColors.ink,
                        bordered: true,
                      ),
                      if (item.isApproved)
                        const _DetailPill(
                          text: 'Committee Verified',
                          bg: AppColors.paidBg,
                          fg: AppColors.forest,
                        )
                      else
                        _DetailPill(
                          text: item.isPending
                              ? 'Pending Approval'
                              : item.isClosed
                                  ? (item.isForSale ? 'Sold' : 'Rented')
                                  : item.status,
                          bg: AppColors.dueBg,
                          fg: AppColors.dueText,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Title & Price
                  Text(
                    item.title,
                    style: AppTypography.uiText(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      height: 1.25,
                    ),
                  ),
                  if (item.price.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      item.price,
                      style: AppTypography.uiText(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                      ),
                    ),
                  ],

                  // Highlights / Dimensions Card
                  if (item.dimensions.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: AppDecorations.softCard(radius: 16),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.chipBg,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              Icons.square_foot_rounded,
                              color: AppColors.forest,
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Highlights & Dimensions',
                                  style: AppTypography.uiText(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.dimensions,
                                  style: AppTypography.uiText(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Full description card
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: AppDecorations.softCard(radius: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Property Details',
                          style: AppTypography.uiText(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.forest,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.description,
                          style: AppTypography.uiText(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.ink,
                          ),
                        ),
                        if (item.adminNote.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Committee note: ${item.adminNote}',
                              style: AppTypography.uiText(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Owner card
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
                            item.siteNo,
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
                                item.ownerName,
                                style: AppTypography.uiText(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Verified Plot Owner · Site ${item.siteNo}',
                                style: AppTypography.uiText(
                                  fontSize: 12.5,
                                  color: AppColors.forest,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (item.contactPhone.isNotEmpty)
                                Text(
                                  item.contactPhone,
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
                        if (item.isApproved)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                await layout.markListingClosed(
                                  item.id,
                                  auth.token,
                                );
                              },
                              icon: const Icon(Icons.check_circle_outline, size: 18),
                              label: Text(
                                item.isForSale ? 'Mark Sold' : 'Mark Rented',
                              ),
                            ),
                          ),
                        if (item.isApproved) const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final nav = Navigator.of(context);
                              await layout.deletePropertyListing(
                                item.id,
                                auth.token,
                              );
                              nav.pop();
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              side: const BorderSide(color: AppColors.danger),
                            ),
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const Text('Remove Listing'),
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

class _DetailPill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final bool bordered;

  const _DetailPill({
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
