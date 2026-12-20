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
import 'community_item_detail_screen.dart';

class CommunityMarketScreen extends StatefulWidget {
  const CommunityMarketScreen({super.key});

  @override
  State<CommunityMarketScreen> createState() => _CommunityMarketScreenState();
}

class _CommunityMarketScreenState extends State<CommunityMarketScreen> {
  static const List<String> _categories = [
    'All',
    'Furniture',
    'Cycles & Vehicles',
    'Appliances & Electronics',
    'Kids & Books',
    'Garden & Plants',
    'Free Giveaway',
    'My Posts',
  ];

  String _selectedCategory = 'All';
  String _search = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final token = context.read<AuthProvider>().token;
      context.read<LayoutProvider>().loadCommunityItems(token);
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

  Future<void> _openWhatsApp(CommunityItem item) async {
    final digits = item.contactPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;
    final phone = digits.length == 10 ? '91$digits' : digits;
    final msg =
        'Namaste ${item.ownerName}, I saw your "${item.title}" (${item.price}) on the Arkavathi Connect Neighbor Buy & Sell board (Site ${item.siteNo}). Is it still available?';
    final uri = Uri.parse(
      'https://wa.me/$phone?text=${Uri.encodeComponent(msg)}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _openPostItemSheet() {
    final auth = context.read<AuthProvider>();
    final resident = auth.resident;
    String category = 'Furniture';
    String condition = 'Gently Used';
    final titleCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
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
                  'Sell or Give Away an Item',
                  style: AppTypography.uiText(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Publishes immediately to Arkavathi Layout neighbors with Site ${resident?.siteNo ?? 'Owner'} shown.',
                  style: AppTypography.uiText(fontSize: 12.5, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'Furniture', child: Text('Furniture (Table, Chair, Sofa)')),
                    DropdownMenuItem(value: 'Cycles & Vehicles', child: Text('Cycles & Vehicles')),
                    DropdownMenuItem(value: 'Appliances & Electronics', child: Text('Appliances & Electronics')),
                    DropdownMenuItem(value: 'Kids & Books', child: Text('Kids Items & Books')),
                    DropdownMenuItem(value: 'Garden & Plants', child: Text('Garden & Plants')),
                    DropdownMenuItem(value: 'Free Giveaway', child: Text('Free Giveaway')),
                    DropdownMenuItem(value: 'Other', child: Text('Other Household Item')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setModalState(() {
                        category = v;
                        if (v == 'Free Giveaway') {
                          condition = 'Free';
                          priceCtrl.text = 'Free';
                        }
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment<String>(value: 'Like New', label: Text('Like New')),
                    ButtonSegment<String>(value: 'Gently Used', label: Text('Used')),
                    ButtonSegment<String>(value: 'Free', label: Text('Free')),
                  ],
                  selected: {condition},
                  onSelectionChanged: (sel) {
                    setModalState(() {
                      condition = sel.first;
                      if (condition == 'Free') {
                        priceCtrl.text = 'Free';
                      } else if (priceCtrl.text.trim().toLowerCase() == 'free') {
                        priceCtrl.clear();
                      }
                    });
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Item Name *',
                    hintText: 'e.g. Kids Cycle, Study Table, Washing Machine',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Price (or Free)',
                          hintText: 'e.g. ₹2,500',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Contact Phone *'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Short Details *',
                    hintText: 'Age, condition, size, or pickup timing...',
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
                                  prefix: 'item',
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
                                : 'Add Item Photos (up to 6)',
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
                                  .createCommunityItem(
                                    category: category,
                                    condition: condition,
                                    title: titleCtrl.text.trim(),
                                    price: priceCtrl.text.trim().isEmpty
                                        ? (condition == 'Free' ? 'Free' : 'Negotiable')
                                        : priceCtrl.text.trim(),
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
                                        ? 'Posted live to Neighbor Buy & Sell!'
                                        : 'Start the server to post items.',
                                  ),
                                ),
                              );
                            } finally {
                              if (sheetCtx.mounted) {
                                setModalState(() => submitting = false);
                              }
                            }
                          },
                    child: Text(submitting ? 'Publishing...' : 'Publish Item Now'),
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
    final mySite = (auth.resident?.siteNo ?? '').toUpperCase();
    final q = _search.trim().toLowerCase();

    final filtered = layout.communityItems.where((it) {
      final isMine = mySite.isNotEmpty && it.siteNo.toUpperCase() == mySite;
      if (_selectedCategory == 'My Posts') {
        if (!isMine) return false;
      } else if (_selectedCategory != 'All') {
        if (it.category != _selectedCategory) return false;
      }
      if (q.isEmpty) return true;
      return it.title.toLowerCase().contains(q) ||
          it.description.toLowerCase().contains(q) ||
          it.category.toLowerCase().contains(q) ||
          it.siteNo.toLowerCase().contains(q) ||
          it.ownerName.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(title: Text(loc.t('buy_sell'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openPostItemSheet,
        backgroundColor: AppColors.forest,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_shopping_cart_rounded),
        label: Text(loc.t('post_item')),
      ),
      body: RefreshIndicator(
        onRefresh: () => layout.loadCommunityItems(auth.token),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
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
                  const Icon(Icons.storefront_outlined, color: AppColors.forest, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Neighbor-to-neighbor items (cycles, tables, appliances, giveaways). Posts go live instantly for verified owners; Committee Admins can remove inappropriate posts anytime.',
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
            const SizedBox(height: 10),
            TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: 'Search cycle, table, sofa, site no...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _categories.map((cat) {
                  final selected = _selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: selected,
                      onSelected: (_) => setState(() => _selectedCategory = cat),
                      selectedColor: AppColors.forest,
                      backgroundColor: Colors.white,
                      labelStyle: AppTypography.uiText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.ink,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: selected ? AppColors.forest : AppColors.border,
                        ),
                      ),
                    ),
                  );
                }).toList(),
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
                    const Icon(Icons.storefront_outlined, size: 44, color: AppColors.muted),
                    const SizedBox(height: 10),
                    Text(
                      'No items posted here yet',
                      style: AppTypography.uiText(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Have an old cycle, study table, or household item? Tap "Post Item" to share with neighbors.',
                      textAlign: TextAlign.center,
                      style: AppTypography.uiText(fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              )
            else
              ...filtered.map((item) {
                final isMine = mySite.isNotEmpty && item.siteNo.toUpperCase() == mySite;
                final photos = item.galleryPhotos;
                void openDetails() {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CommunityItemDetailScreen(item: item),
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
                                      _Pill(
                                        text: item.category,
                                        bg: AppColors.paidBg,
                                        fg: AppColors.forest,
                                      ),
                                      _Pill(
                                        text: item.condition,
                                        bg: AppColors.surfaceBg,
                                        fg: AppColors.ink,
                                      ),
                                      if (item.isSold)
                                        const _Pill(
                                          text: 'Sold',
                                          bg: AppColors.dueBg,
                                          fg: AppColors.dueText,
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
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: AppTypography.uiText(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                if (item.price.isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.isFree
                                          ? AppColors.paidBg
                                          : const Color(0xFFFFF4E0),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      item.price,
                                      style: AppTypography.uiText(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: item.isFree
                                            ? AppColors.paidText
                                            : const Color(0xFF9A5B00),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 7),
                            Text(
                              item.description,
                              style: AppTypography.uiText(
                                fontSize: 13.5,
                                color: AppColors.ink,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Divider(height: 1, color: AppColors.border),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 15,
                                  backgroundColor: AppColors.paidBg,
                                  child: Text(
                                    item.siteNo,
                                    style: AppTypography.uiText(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.forest,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    'Site ${item.siteNo} · ${item.ownerName}',
                                    style: AppTypography.uiText(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (!item.isSold && item.contactPhone.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _callPhone(item.contactPhone),
                                      icon: const Icon(Icons.call_rounded, size: 17),
                                      label: const Text('Call Neighbor'),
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
                              ),
                            ],
                            if (isMine) ...[
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => layout.setCommunityItemStatus(
                                      item.id,
                                      item.isSold ? 'Available' : 'Sold',
                                      auth.token,
                                    ),
                                    icon: Icon(
                                      item.isSold
                                          ? Icons.refresh_rounded
                                          : Icons.check_circle_outline,
                                      size: 17,
                                    ),
                                    label: Text(item.isSold ? 'Re-open' : 'Mark Sold'),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => layout.deleteCommunityItem(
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

class _Pill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;

  const _Pill({required this.text, required this.bg, required this.fg});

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
