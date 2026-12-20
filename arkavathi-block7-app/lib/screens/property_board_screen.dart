import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/community_models.dart';
import '../providers/auth_provider.dart';
import '../providers/layout_provider.dart';
import '../providers/locale_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_carousel.dart';
import 'property_detail_screen.dart';

class PropertyBoardScreen extends StatefulWidget {
  const PropertyBoardScreen({super.key});

  @override
  State<PropertyBoardScreen> createState() => _PropertyBoardScreenState();
}

class _PropertyBoardScreenState extends State<PropertyBoardScreen> {
  String _filter = 'All'; // 'All' | 'For Rent' | 'For Sale' | 'Mine'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final token = context.read<AuthProvider>().token;
      context.read<LayoutProvider>().loadPropertyListings(token);
    });
  }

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

  void _openPostListingSheet() {
    final auth = context.read<AuthProvider>();
    final resident = auth.resident;
    String listingType = 'For Rent';
    String propertyType = 'House / Floor';
    final titleCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final dimensionsCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(text: resident?.phone ?? '');
    final descCtrl = TextEditingController();
    final List<String> uploadedPhotos = [];
    bool uploadingPhoto = false;
    bool submitting = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Post Rental or Plot for Sale',
                  style: AppTypography.uiText(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your site (${resident?.siteNo ?? 'Verified Owner'}) is attached automatically. Listings go live once approved by the Association Committee.',
                  style: AppTypography.uiText(fontSize: 12.5, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment<String>(
                      value: 'For Rent',
                      icon: Icon(Icons.key_rounded, size: 16),
                      label: Text('For Rent'),
                    ),
                    ButtonSegment<String>(
                      value: 'For Sale',
                      icon: Icon(Icons.sell_outlined, size: 16),
                      label: Text('For Sale'),
                    ),
                  ],
                  selected: {listingType},
                  onSelectionChanged: (sel) {
                    setModalState(() {
                      listingType = sel.first;
                      propertyType = listingType == 'For Sale'
                          ? 'Residential Plot'
                          : 'House / Floor';
                    });
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: propertyType,
                  decoration: const InputDecoration(labelText: 'Property Type'),
                  items: const [
                    DropdownMenuItem(value: 'House / Floor', child: Text('House / Floor (2 BHK / 3 BHK)')),
                    DropdownMenuItem(value: '1 BHK / Portion', child: Text('1 BHK / Single Portion')),
                    DropdownMenuItem(value: 'Independent House', child: Text('Independent House / Villa')),
                    DropdownMenuItem(value: 'Residential Plot', child: Text('Residential Plot / Site')),
                    DropdownMenuItem(value: 'Commercial Space', child: Text('Shop / Commercial Space')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => propertyType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: 'Headline / Title *',
                    hintText: listingType == 'For Sale'
                        ? 'e.g. 30×40 East-Facing Plot in Block A'
                        : 'e.g. 2 BHK First Floor for Family Rent',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        decoration: InputDecoration(
                          labelText: listingType == 'For Sale'
                              ? 'Expected Price'
                              : 'Monthly Rent',
                          hintText: listingType == 'For Sale'
                              ? 'e.g. ₹42 Lakhs'
                              : 'e.g. ₹14,000 / mo',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Contact Phone *',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dimensionsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Size / Facing / Highlights',
                    hintText: 'e.g. 1,200 sq.ft · East Facing · Car Parking',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Details / Message *',
                    hintText: 'Share floor, water supply, deposit, road width, or availability...',
                  ),
                ),
                const SizedBox(height: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OutlinedButton.icon(
                      onPressed: uploadingPhoto || uploadedPhotos.length >= 6
                          ? null
                          : () async {
                              final token = auth.token;
                              if (token == null || token.isEmpty) return;
                              final picked = await ImagePicker().pickImage(
                                source: ImageSource.gallery,
                                maxWidth: 1400,
                                imageQuality: 82,
                              );
                              if (picked == null) return;
                              setModalState(() => uploadingPhoto = true);
                              try {
                                final bytes = await picked.readAsBytes();
                                final url = await ApiService().uploadImage(
                                  bytes: bytes,
                                  filename: picked.name,
                                  prefix: 'listing',
                                  token: token,
                                );
                                setModalState(() => uploadedPhotos.add(url));
                              } catch (_) {
                              } finally {
                                if (sheetCtx.mounted) {
                                  setModalState(() => uploadingPhoto = false);
                                }
                              }
                            },
                      icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                      label: Text(
                        uploadingPhoto
                            ? 'Uploading...'
                            : uploadedPhotos.isNotEmpty
                                ? 'Add Another Photo (${uploadedPhotos.length}/6)'
                                : 'Add Property Photos (up to 6)',
                      ),
                    ),
                    if (uploadedPhotos.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 62,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: uploadedPhotos.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final url = uploadedPhotos[idx];
                            return Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.network(
                                    ApiService.resolveImageUrl(url),
                                    width: 62,
                                    height: 62,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                                  ),
                                ),
                                Positioned(
                                  top: 2,
                                  right: 2,
                                  child: GestureDetector(
                                    onTap: () => setModalState(() => uploadedPhotos.removeAt(idx)),
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                        color: Colors.black87,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.close, size: 13, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (titleCtrl.text.trim().isEmpty ||
                                descCtrl.text.trim().isEmpty) {
                              return;
                            }
                            setModalState(() => submitting = true);
                            try {
                              final token = auth.token;
                              final nav = Navigator.of(sheetCtx);
                              final messenger = ScaffoldMessenger.of(context);
                              final created = await context
                                  .read<LayoutProvider>()
                                  .createPropertyListing(
                                    listingType: listingType,
                                    propertyType: propertyType,
                                    title: titleCtrl.text.trim(),
                                    price: priceCtrl.text.trim(),
                                    dimensions: dimensionsCtrl.text.trim(),
                                    description: descCtrl.text.trim(),
                                    contactPhone: phoneCtrl.text.trim(),
                                    photoUrl: uploadedPhotos.isNotEmpty
                                        ? uploadedPhotos.first
                                        : '',
                                    photos: List<String>.from(uploadedPhotos),
                                    token: token,
                                  );
                              nav.pop();
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    created != null
                                        ? 'Submitted! Your listing will appear to all residents once approved by the Committee.'
                                        : 'Start the server to submit property listings.',
                                  ),
                                ),
                              );
                            } finally {
                              if (sheetCtx.mounted) {
                                setModalState(() => submitting = false);
                              }
                            }
                          },
                    child: Text(
                      submitting ? 'Submitting...' : 'Submit for Committee Approval',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final layout = context.watch<LayoutProvider>();
    final loc = context.watch<LocaleProvider>();
    final auth = context.watch<AuthProvider>();
    final isOwner = auth.isOwner;
    final mySite = (auth.resident?.siteNo ?? '').toUpperCase();

    final filtered = layout.propertyListings.where((item) {
      final isMine = isOwner && mySite.isNotEmpty && item.siteNo.toUpperCase() == mySite;
      if (_filter == 'Mine') return isMine;
      // On public tabs show Approved listings + owner's own pending ones
      if (!item.isApproved && !isMine) return false;
      if (_filter == 'For Rent') return !item.isForSale && !item.isClosed;
      if (_filter == 'For Sale') return item.isForSale && !item.isClosed;
      return !item.isClosed || isMine;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(title: Text(loc.t('rent_sell'))),
      floatingActionButton: isOwner
          ? FloatingActionButton.extended(
              onPressed: _openPostListingSheet,
              backgroundColor: AppColors.forest,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_home_work_outlined),
              label: Text(loc.t('post_property')),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => layout.loadPropertyListings(auth.token),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            // Direct-owner community disclaimer
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.paidBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.forest.withValues(alpha: 0.16)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.verified_user_outlined, color: AppColors.forest, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Verified BDA plot owners only · Committee approved before publishing. Arkavathi Connect does not charge brokerage.',
                      style: AppTypography.uiText(
                        fontSize: 12,
                        color: AppColors.forest,
                        height: 1.38,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Filter chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _filter == 'All',
                    onTap: () => setState(() => _filter = 'All'),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: loc.t('for_rent'),
                    selected: _filter == 'For Rent',
                    onTap: () => setState(() => _filter = 'For Rent'),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: loc.t('for_sale'),
                    selected: _filter == 'For Sale',
                    onTap: () => setState(() => _filter = 'For Sale'),
                  ),
                  const SizedBox(width: 8),
                  if (isOwner)
                    _FilterChip(
                      label: loc.t('my_posts'),
                      selected: _filter == 'Mine',
                      onTap: () => setState(() => _filter = 'Mine'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.home_work_outlined, size: 44, color: AppColors.muted),
                    const SizedBox(height: 10),
                    Text(
                      'No listings in this category yet',
                      style: AppTypography.uiText(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap "Post Property" below to list a house/floor for rent or your plot for sale.',
                      textAlign: TextAlign.center,
                      style: AppTypography.uiText(fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              )
            else
              ...filtered.map((item) {
                final isMine = isOwner && mySite.isNotEmpty && item.siteNo.toUpperCase() == mySite;
                final photos = item.galleryPhotos;
                void openDetails() {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PropertyDetailScreen(listing: item),
                    ),
                  );
                }

                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (photos.isNotEmpty)
                        GestureDetector(
                          onTap: openDetails,
                          child: PhotoCarousel(
                            photoUrls: photos,
                            height: 185,
                            enableFullscreen: false,
                          ),
                        ),
                      InkWell(
                        onTap: openDetails,
                        child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      _Badge(
                                        text: item.listingType,
                                        bg: item.isForSale
                                            ? const Color(0xFFFFF4E0)
                                            : AppColors.paidBg,
                                        fg: item.isForSale
                                            ? const Color(0xFF9A5B00)
                                            : AppColors.paidText,
                                      ),
                                      _Badge(
                                        text: item.propertyType,
                                        bg: AppColors.surfaceBg,
                                        fg: AppColors.ink,
                                      ),
                                      if (!item.isApproved)
                                        _Badge(
                                          text: item.isPending
                                              ? 'Pending Approval'
                                              : item.isClosed
                                                  ? (item.isForSale ? 'Sold' : 'Rented')
                                                  : item.status,
                                          bg: item.isPending
                                              ? const Color(0xFFFFF4E0)
                                              : AppColors.dueBg,
                                          fg: item.isPending
                                              ? const Color(0xFF9A5B00)
                                              : AppColors.dueText,
                                        ),
                                    ],
                                  ),
                                ),
                                Text(
                                  'View details →',
                                  style: AppTypography.uiText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.forest,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Text(
                              item.title,
                              style: AppTypography.uiText(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                            if (item.price.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                item.price,
                                style: AppTypography.uiText(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.forest,
                                ),
                              ),
                            ],
                            if (item.dimensions.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                item.dimensions,
                                style: AppTypography.uiText(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              item.description,
                              style: AppTypography.uiText(
                                fontSize: 13.5,
                                color: AppColors.ink,
                                height: 1.4,
                              ),
                            ),
                            if (item.adminNote.isNotEmpty && !item.isApproved) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(9),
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
                            const SizedBox(height: 12),
                            const Divider(height: 1, color: AppColors.border),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: AppColors.paidBg,
                                  child: Text(
                                    item.siteNo,
                                    style: AppTypography.uiText(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.forest,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Site ${item.siteNo} · ${item.ownerName}',
                                        style: AppTypography.uiText(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                      if (item.contactPhone.isNotEmpty)
                                        Text(
                                          item.contactPhone,
                                          style: AppTypography.uiText(
                                            fontSize: 12,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                if (item.contactPhone.isNotEmpty && !item.isClosed) ...[
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _callPhone(item.contactPhone),
                                      icon: const Icon(Icons.call_rounded, size: 17),
                                      label: const Text('Call Owner'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: () => _openWhatsApp(item),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: const Color(0xFF1F7A3E),
                                      ),
                                      icon: const Icon(Icons.chat_rounded, size: 17),
                                      label: const Text('WhatsApp'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (isMine) ...[
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (item.isApproved)
                                    TextButton.icon(
                                      onPressed: () => layout.markListingClosed(
                                        item.id,
                                        auth.token,
                                      ),
                                      icon: const Icon(Icons.check_circle_outline, size: 17),
                                      label: Text(
                                        item.isForSale ? 'Mark Sold' : 'Mark Rented',
                                      ),
                                    ),
                                  TextButton.icon(
                                    onPressed: () => layout.deletePropertyListing(
                                      item.id,
                                      auth.token,
                                    ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.danger,
                                    ),
                                    icon: const Icon(Icons.delete_outline, size: 17),
                                    label: const Text('Remove'),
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
              }),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.forest,
      backgroundColor: Colors.white,
      labelStyle: AppTypography.uiText(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.ink,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? AppColors.forest : AppColors.border,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;

  const _Badge({required this.text, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: AppTypography.uiText(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
