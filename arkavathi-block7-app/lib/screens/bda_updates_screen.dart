import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/bda_update.dart';
import '../providers/auth_provider.dart';
import '../providers/layout_provider.dart';
import '../providers/locale_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';

/// Dedicated BDA Updates tab for Arkavathi Layout 7th Block (Jakkur).
/// Shows official BDA/BBMP/BWSSB/BESCOM circulars, Block 7 infra progress,
/// category filter chips, search, and quick links to official portals.
class BdaUpdatesScreen extends StatefulWidget {
  final bool showBack;

  const BdaUpdatesScreen({super.key, this.showBack = false});

  @override
  State<BdaUpdatesScreen> createState() => _BdaUpdatesScreenState();
}

class _BdaUpdatesScreenState extends State<BdaUpdatesScreen> {
  String _selectedCategory = 'All';
  String _search = '';

  static const List<String> _categories = [
    'All',
    'e-Khata & BBMP',
    'Cauvery & UGD',
    'Infra & Roads',
    'Allotment & Possession',
    'Legal & REDO',
    'BESCOM & Civic',
  ];

  Future<void> _openPortal(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final layout = context.watch<LayoutProvider>();
    final loc = context.watch<LocaleProvider>();
    final token = context.watch<AuthProvider>().token;
    final settings = layout.settings;

    final roadsPct = int.tryParse(settings['infraRoads'] ?? '78') ?? 78;
    final waterPct = int.tryParse(settings['infraWater'] ?? '65') ?? 65;
    final ugdPct = int.tryParse(settings['infraUgd'] ?? '72') ?? 72;
    final lightsPct = int.tryParse(settings['infraLights'] ?? '85') ?? 85;

    final filtered = layout.bdaUpdates.where((u) {
      final matchCat = _selectedCategory == 'All' ||
          u.category.toLowerCase() == _selectedCategory.toLowerCase();
      final q = _search.trim().toLowerCase();
      final matchSearch = q.isEmpty ||
          u.title.toLowerCase().contains(q) ||
          u.circularNo.toLowerCase().contains(q) ||
          u.summary.toLowerCase().contains(q) ||
          u.category.toLowerCase().contains(q);
      return matchCat && matchSearch;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      body: Column(
        children: [
          BrandedHeader(
            title: loc.t('bda_updates'),
            subtitle: 'Arkavathi Layout · BDA, North Bengaluru',
            showBack: widget.showBack,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => layout.refresh(token: token),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                children: [
                  // Block 7 Infra Progress Strip
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: AppDecorations.softCard(radius: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.insights_outlined,
                              size: 17,
                              color: AppColors.forest,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'Layout Civic Infra Tracker',
                              style: AppTypography.displayTitle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: AppColors.ink,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'BDA / BBMP',
                              style: AppTypography.uiText(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 11),
                        Row(
                          children: [
                            Expanded(
                              child: _InfraStatPill(label: 'Roads', pct: roadsPct),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _InfraStatPill(label: 'Cauvery', pct: waterPct),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _InfraStatPill(label: 'UGD', pct: ugdPct),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _InfraStatPill(label: 'Lights', pct: lightsPct),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Official Portals Quick Row
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _PortalQuickChip(
                          icon: Icons.account_balance_outlined,
                          label: 'BDA Portal',
                          onTap: () => _openPortal('https://bdabangalore.org/'),
                        ),
                        const SizedBox(width: 8),
                        _PortalQuickChip(
                          icon: Icons.badge_outlined,
                          label: 'BBMP e-Khata',
                          onTap: () => _openPortal('https://bbmpeaasthi.karnataka.gov.in/'),
                        ),
                        const SizedBox(width: 8),
                        _PortalQuickChip(
                          icon: Icons.water_drop_outlined,
                          label: 'BWSSB Water',
                          onTap: () => _openPortal('https://bwssb.karnataka.gov.in/'),
                        ),
                        const SizedBox(width: 8),
                        _PortalQuickChip(
                          icon: Icons.bolt_outlined,
                          label: 'BESCOM',
                          onTap: () => _openPortal('https://bescom.karnataka.gov.in/'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Search box
                  TextField(
                    onChanged: (v) => setState(() => _search = v),
                    style: AppTypography.uiText(fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'Search BDA circular no, e-Khata, Cauvery, roads...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Category filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final cat in _categories) ...[
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => setState(() => _selectedCategory = cat),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: _selectedCategory == cat
                                    ? AppColors.forest
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: _selectedCategory == cat
                                      ? AppColors.forest
                                      : AppColors.border,
                                ),
                              ),
                              child: Text(
                                cat,
                                style: AppTypography.uiText(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: _selectedCategory == cat
                                      ? Colors.white
                                      : AppColors.ink,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Circulars list
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 36),
                      child: Center(
                        child: Text(
                          'No BDA updates match your filter.',
                          style: AppTypography.uiText(color: AppColors.muted),
                        ),
                      ),
                    )
                  else
                    for (final item in filtered)
                      _BdaUpdateCard(
                        item: item,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => BdaUpdateDetailScreen(update: item),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfraStatPill extends StatelessWidget {
  final String label;
  final int pct;

  const _InfraStatPill({required this.label, required this.pct});

  @override
  Widget build(BuildContext context) {
    final val = (pct / 100.0).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceBg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$pct%',
            style: AppTypography.displayTitle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.uiText(fontSize: 11, color: AppColors.muted),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: val,
              minHeight: 4,
              backgroundColor: AppColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.forestSoft),
            ),
          ),
        ],
      ),
    );
  }
}

class _PortalQuickChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PortalQuickChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.chipBg,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: AppColors.sageLight),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.forest),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.uiText(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.forest,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.open_in_new_rounded, size: 12, color: AppColors.forestSoft),
          ],
        ),
      ),
    );
  }
}

class _BdaUpdateCard extends StatelessWidget {
  final BdaUpdate item;
  final VoidCallback onTap;

  const _BdaUpdateCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppDecorations.softCard(radius: 16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.chipBg,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      item.category,
                      style: AppTypography.uiText(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                  if (item.isImportant)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.dueBg,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        'Important',
                        style: AppTypography.uiText(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.dueText,
                        ),
                      ),
                    ),
                  Text(
                    item.issuedDate,
                    style: AppTypography.uiText(fontSize: 11.5, color: AppColors.muted),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                item.title,
                style: AppTypography.displayTitle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink,
                  height: 1.28,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                item.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.uiText(
                  fontSize: 13,
                  color: AppColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (item.circularNo.isNotEmpty)
                    Expanded(
                      child: Text(
                        'Ref: ${item.circularNo}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.uiText(
                          fontSize: 11.5,
                          color: AppColors.forestSoft,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Read circular',
                        style: AppTypography.uiText(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.forest,
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: AppColors.forest,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BdaUpdateDetailScreen extends StatelessWidget {
  final BdaUpdate update;

  const BdaUpdateDetailScreen({super.key, required this.update});

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(title: const Text('BDA Notification')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: AppDecorations.softCard(radius: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.chipBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        update.category,
                        style: AppTypography.uiText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.forest,
                        ),
                      ),
                    ),
                    if (update.isImportant)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.dueBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Important Notice',
                          style: AppTypography.uiText(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.dueText,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  update.title,
                  style: AppTypography.displayTitle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                    height: 1.28,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.muted),
                    const SizedBox(width: 6),
                    Text(
                      update.issuedDate,
                      style: AppTypography.uiText(fontSize: 12.5, color: AppColors.muted),
                    ),
                    if (update.circularNo.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          update.circularNo,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.uiText(
                            fontSize: 12,
                            color: AppColors.forestSoft,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1, color: AppColors.border),
                ),
                Text(
                  update.body,
                  style: AppTypography.uiText(
                    fontSize: 14,
                    color: AppColors.ink,
                    height: 1.55,
                  ),
                ),
                if (update.sourceUrl.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _openUrl(update.sourceUrl),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('Open Official BDA / Civic Portal'),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    const AssociationSeal(size: 52),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Verified civic update shared for Arkavathi Layout (BDA) plot owners & residents.',
                        style: AppTypography.uiText(
                          fontSize: 12,
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
