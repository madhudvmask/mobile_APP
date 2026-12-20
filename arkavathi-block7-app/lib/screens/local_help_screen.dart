import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/local_help_models.dart';
import '../providers/auth_provider.dart';
import '../providers/layout_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/report_content_dialog.dart';

/// Local Help & Jobs screen with 2 complementary tabs:
/// 1) Need Help / Jobs (instant publish by verified Owners & Tenants, 15-day lifespan)
/// 2) Trusted Helpers (permanent neighbor-vouched directory with +1 Vouch)
class LocalHelpScreen extends StatefulWidget {
  const LocalHelpScreen({super.key});

  @override
  State<LocalHelpScreen> createState() => _LocalHelpScreenState();
}

class _LocalHelpScreenState extends State<LocalHelpScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const List<String> _categories = [
    'All',
    'Plumber',
    'Electrician',
    'Nanny / Maid',
    'Cook',
    'Driver',
    'Carpenter',
    'AC / Appliance',
    'Tutor',
    'Other',
  ];

  String _reqCategory = 'All';
  String _helperCategory = 'All';
  bool _onlyAvailableHelpers = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(() {
        if (mounted) setState(() {});
      });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final token = context.read<AuthProvider>().token;
      context.read<LayoutProvider>().loadLocalHelp(token);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _callPhone(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: digits);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWhatsApp(String phone, String message) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;
    final full = digits.length == 10 ? '91$digits' : digits;
    final uri = Uri.parse(
      'https://wa.me/$full?text=${Uri.encodeComponent(message)}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _openPostRequirementSheet() {
    final auth = context.read<AuthProvider>();
    final resident = auth.resident;
    String category = 'Plumber';
    String jobType = 'One-time';
    String urgency = 'This Week';
    final titleCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(text: resident?.phone ?? '');
    final descCtrl = TextEditingController();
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
                  'Post Help / Job Requirement',
                  style: AppTypography.displayTitle(
                    fontSize: 19,
                    fontWeight: FontWeight.w500,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Publishes instantly to Arkavathi Layout neighbors. Posts stay active for 15 days and can be marked Filled anytime.',
                  style: AppTypography.uiText(
                    fontSize: 12.2,
                    color: AppColors.muted,
                    height: 1.38,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration: const InputDecoration(labelText: 'Category'),
                        items: _categories
                            .where((c) => c != 'All')
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => category = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: jobType,
                        decoration: const InputDecoration(labelText: 'Work Type'),
                        items: const [
                          DropdownMenuItem(value: 'One-time', child: Text('One-time')),
                          DropdownMenuItem(value: 'Part-time', child: Text('Part-time')),
                          DropdownMenuItem(value: 'Full-time', child: Text('Full-time')),
                        ],
                        onChanged: (v) {
                          if (v != null) setModalState(() => jobType = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: urgency,
                  decoration: const InputDecoration(labelText: 'Urgency'),
                  items: const [
                    DropdownMenuItem(value: 'Urgent', child: Text('Urgent (Today / Tomorrow)')),
                    DropdownMenuItem(value: 'This Week', child: Text('This Week')),
                    DropdownMenuItem(value: 'Flexible', child: Text('Flexible')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => urgency = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'What do you need? *',
                    hintText: 'e.g. Need Nanny (9–6) or Plumber for tank leak',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: budgetCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Budget / Salary (optional)',
                          hintText: 'e.g. ₹15,000 / mo',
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
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Details / Timings / Cross Road *',
                    hintText: 'Share preferred timings, language, experience or location...',
                  ),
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
                              final nav = Navigator.of(sheetCtx);
                              final messenger = ScaffoldMessenger.of(context);
                              await context.read<LayoutProvider>().createHelpRequest(
                                    category: category,
                                    jobType: jobType,
                                    urgency: urgency,
                                    title: titleCtrl.text.trim(),
                                    budget: budgetCtrl.text.trim(),
                                    description: descCtrl.text.trim(),
                                    contactPhone: phoneCtrl.text.trim(),
                                    token: auth.token,
                                    localSiteNo: resident?.siteNo ?? '7B-218',
                                    localName: resident?.name ?? 'Resident',
                                    localRole: resident?.role ?? 'owner',
                                  );
                              nav.pop();
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Posted live to Arkavathi neighbors!'),
                                ),
                              );
                            } finally {
                              if (sheetCtx.mounted) {
                                setModalState(() => submitting = false);
                              }
                            }
                          },
                    child: Text(submitting ? 'Posting...' : 'Post Now'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openRecommendSheet(HelpRequest req) {
    final auth = context.read<AuthProvider>();
    final resident = auth.resident;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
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
                  'Recommend a Helper',
                  style: AppTypography.displayTitle(
                    fontSize: 19,
                    fontWeight: FontWeight.w500,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'For: ${req.title} (Site ${req.siteNo})',
                  style: AppTypography.uiText(fontSize: 12.5, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Helper Name *',
                    hintText: 'e.g. Raju Plumber / Lakshmi',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Helper Phone *',
                    hintText: '10-digit mobile number',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Quick Note / Reference',
                    hintText: 'e.g. Fixed our sump motor, punctual & reasonable charges',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (nameCtrl.text.trim().isEmpty ||
                                phoneCtrl.text.trim().isEmpty) {
                              return;
                            }
                            setModalState(() => submitting = true);
                            try {
                              final nav = Navigator.of(sheetCtx);
                              final messenger = ScaffoldMessenger.of(context);
                              await context.read<LayoutProvider>().addHelpRecommendation(
                                    requestId: req.id,
                                    helperName: nameCtrl.text.trim(),
                                    helperPhone: phoneCtrl.text.trim(),
                                    note: noteCtrl.text.trim(),
                                    token: auth.token,
                                    localSiteNo: resident?.siteNo ?? '7B-218',
                                    localName: resident?.name ?? 'Neighbor',
                                  );
                              nav.pop();
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Recommendation shared with neighbor!'),
                                ),
                              );
                            } finally {
                              if (sheetCtx.mounted) {
                                setModalState(() => submitting = false);
                              }
                            }
                          },
                    child: Text(submitting ? 'Sharing...' : 'Share Recommendation'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openAddHelperSheet() {
    final auth = context.read<AuthProvider>();
    final resident = auth.resident;
    String category = 'Plumber';
    String availability = 'On-Call';
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final expCtrl = TextEditingController();
    final areaCtrl = TextEditingController(text: 'Arkavathi Layout & Jakkur');
    final notesCtrl = TextEditingController();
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
                  'Add Trusted Local Helper',
                  style: AppTypography.displayTitle(
                    fontSize: 19,
                    fontWeight: FontWeight.w500,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Share a reliable plumber, nanny, cook, driver, or technician who has served your home in Arkavathi Layout.',
                  style: AppTypography.uiText(fontSize: 12.2, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration: const InputDecoration(labelText: 'Skill / Trade'),
                        items: _categories
                            .where((c) => c != 'All')
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => category = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: availability,
                        decoration: const InputDecoration(labelText: 'Availability'),
                        items: const [
                          DropdownMenuItem(value: 'On-Call', child: Text('On-Call')),
                          DropdownMenuItem(
                            value: 'Available for Work',
                            child: Text('Available for Work'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setModalState(() => availability = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Helper Full Name *',
                    hintText: 'e.g. Suresh Gowda / Annapurna Cook',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Mobile Number *',
                    hintText: '10-digit phone number',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: expCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Skills / Experience',
                    hintText: 'e.g. 8 yrs · Sump motor, solar geyser & Cauvery line',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: areaCtrl,
                  decoration: const InputDecoration(labelText: 'Service Area'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Your Feedback / Timings',
                    hintText: 'e.g. Has 1 free morning slot 8–10 AM, very punctual',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (nameCtrl.text.trim().isEmpty ||
                                phoneCtrl.text.trim().isEmpty) {
                              return;
                            }
                            setModalState(() => submitting = true);
                            try {
                              final nav = Navigator.of(sheetCtx);
                              final messenger = ScaffoldMessenger.of(context);
                              await context.read<LayoutProvider>().createLocalHelper(
                                    category: category,
                                    name: nameCtrl.text.trim(),
                                    phone: phoneCtrl.text.trim(),
                                    availability: availability,
                                    experience: expCtrl.text.trim(),
                                    area: areaCtrl.text.trim(),
                                    notes: notesCtrl.text.trim(),
                                    token: auth.token,
                                    localSiteNo: resident?.siteNo ?? '7B-218',
                                    localName: resident?.name ?? 'Resident',
                                  );
                              nav.pop();
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Added to Trusted Helpers!'),
                                ),
                              );
                            } finally {
                              if (sheetCtx.mounted) {
                                setModalState(() => submitting = false);
                              }
                            }
                          },
                    child: Text(submitting ? 'Saving...' : 'Save to Trusted Helpers'),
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
    final auth = context.watch<AuthProvider>();
    final mySite = (auth.resident?.siteNo ?? '').toUpperCase();

    final visibleRequests = layout.helpRequests.where((req) {
      final isMine = mySite.isNotEmpty && req.siteNo.toUpperCase() == mySite;
      // Hide posts expired 15+ days for other neighbors unless poster owns them
      if (req.isExpired15Days && !isMine) return false;
      if (_reqCategory == 'All') return true;
      return req.category == _reqCategory;
    }).toList();

    final visibleHelpers = layout.localHelpers.where((h) {
      if (_onlyAvailableHelpers && !h.isAvailableForWork) return false;
      if (_helperCategory == 'All') return true;
      return h.category == _helperCategory;
    }).toList();

    final isTab0 = _tabController.index == 0;

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        title: const Text('Local Help & Jobs'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Need Help / Jobs'),
            Tab(text: 'Trusted Helpers'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: isTab0 ? _openPostRequirementSheet : _openAddHelperSheet,
        backgroundColor: AppColors.forest,
        foregroundColor: Colors.white,
        icon: Icon(isTab0 ? Icons.post_add_rounded : Icons.person_add_alt_1_outlined),
        label: Text(isTab0 ? 'Post Requirement' : 'Add Helper'),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ==================== TAB 1: NEED HELP / JOBS ====================
          RefreshIndicator(
            onRefresh: () => layout.loadLocalHelp(auth.token),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                const _SafetyBanner(
                  text:
                      'Instant resident board for Plumbers, Nannies, Cooks, Drivers & more. Open posts stay active for 15 days; please verify Aadhaar/ID before hiring.',
                ),
                const SizedBox(height: 12),
                _CategoryChipStrip(
                  categories: _categories,
                  selected: _reqCategory,
                  onSelect: (c) => setState(() => _reqCategory = c),
                ),
                const SizedBox(height: 14),
                if (visibleRequests.isEmpty)
                  _EmptyCard(
                    icon: Icons.handyman_outlined,
                    title: 'No requirements in this category yet',
                    subtitle: 'Tap "Post Requirement" below to ask Arkavathi neighbors for recommendations.',
                  )
                else
                  for (final req in visibleRequests)
                    _HelpRequestCard(
                      req: req,
                      isMine: mySite.isNotEmpty && req.siteNo.toUpperCase() == mySite,
                      onCall: () => _callPhone(req.contactPhone),
                      onWhatsApp: () => _openWhatsApp(
                        req.contactPhone,
                        'Namaste ${req.postedByName}, I saw your "${req.title}" post on Arkavathi Connect Local Help & Jobs.',
                      ),
                      onRecommend: () => _openRecommendSheet(req),
                      onCallRecommended: _callPhone,
                      onToggleFilled: () => layout.markHelpRequestStatus(
                        req.id,
                        req.isFilled ? 'Open' : 'Filled',
                        auth.token,
                      ),
                      onDelete: () => layout.deleteHelpRequest(req.id, auth.token),
                      onReport: () => showReportContentDialog(
                        context,
                        contentType: 'help_request',
                        contentId: req.id,
                        contentTitle: req.title,
                      ),
                    ),
              ],
            ),
          ),

          // ==================== TAB 2: TRUSTED HELPERS ====================
          RefreshIndicator(
            onRefresh: () => layout.loadLocalHelp(auth.token),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                const _SafetyBanner(
                  text:
                      'Neighbor-vouched plumbers, electricians, nannies, cooks & drivers serving Arkavathi Layout. Tap "+1 Vouch" if you had a good experience.',
                ),
                const SizedBox(height: 12),
                _CategoryChipStrip(
                  categories: _categories,
                  selected: _helperCategory,
                  onSelect: (c) => setState(() => _helperCategory = c),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilterChip(
                    label: const Text('Available for New House / Job only'),
                    selected: _onlyAvailableHelpers,
                    onSelected: (v) => setState(() => _onlyAvailableHelpers = v),
                    selectedColor: AppColors.paidBg,
                    checkmarkColor: AppColors.forest,
                    labelStyle: AppTypography.uiText(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.forest,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (visibleHelpers.isEmpty)
                  _EmptyCard(
                    icon: Icons.people_outline_rounded,
                    title: 'No trusted helpers listed here yet',
                    subtitle: 'Know a reliable plumber, cook, or driver? Tap "Add Helper" below to share with neighbors.',
                  )
                else
                  for (final helper in visibleHelpers)
                    _LocalHelperCard(
                      helper: helper,
                      isMine: mySite.isNotEmpty &&
                          helper.addedBySiteNo.toUpperCase() == mySite,
                      onCall: () => _callPhone(helper.phone),
                      onWhatsApp: () => _openWhatsApp(
                        helper.phone,
                        'Namaste ${helper.name}, got your contact from Arkavathi Connect residents directory. Are you available?',
                      ),
                      onVouch: () => layout.toggleHelperVouch(helper.id, auth.token),
                      onDelete: () => layout.deleteLocalHelper(helper.id, auth.token),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SafetyBanner extends StatelessWidget {
  final String text;
  const _SafetyBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.chipBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.verified_user_outlined, color: AppColors.forest, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: AppTypography.uiText(
                fontSize: 12,
                color: AppColors.forest,
                height: 1.38,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChipStrip extends StatelessWidget {
  final List<String> categories;
  final String selected;
  final ValueChanged<String> onSelect;

  const _CategoryChipStrip({
    required this.categories,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final cat in categories) ...[
            ChoiceChip(
              label: Text(cat),
              selected: selected == cat,
              onSelected: (_) => onSelect(cat),
              selectedColor: AppColors.forest,
              backgroundColor: Colors.white,
              labelStyle: AppTypography.uiText(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: selected == cat ? Colors.white : AppColors.ink,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: selected == cat ? AppColors.forest : AppColors.border,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: AppDecorations.softCard(radius: 16),
      child: Column(
        children: [
          Icon(icon, size: 42, color: AppColors.muted),
          const SizedBox(height: 10),
          Text(
            title,
            style: AppTypography.displayTitle(
              fontSize: 15.5,
              fontWeight: FontWeight.w500,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTypography.uiText(fontSize: 12.5, color: AppColors.muted, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _HelpRequestCard extends StatelessWidget {
  final HelpRequest req;
  final bool isMine;
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;
  final VoidCallback onRecommend;
  final ValueChanged<String> onCallRecommended;
  final VoidCallback onToggleFilled;
  final VoidCallback onDelete;
  final VoidCallback onReport;

  const _HelpRequestCard({
    required this.req,
    required this.isMine,
    required this.onCall,
    required this.onWhatsApp,
    required this.onRecommend,
    required this.onCallRecommended,
    required this.onToggleFilled,
    required this.onDelete,
    required this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: AppDecorations.softCard(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _Pill(text: req.category, bg: AppColors.chipBg, fg: AppColors.forest),
              _Pill(text: req.jobType, bg: AppColors.surfaceBg, fg: AppColors.ink),
              if (req.isUrgent && req.isOpen)
                const _Pill(text: 'Urgent', bg: Color(0xFFFDECEC), fg: Color(0xFFB71C1C)),
              if (req.isFilled)
                const _Pill(text: 'Filled', bg: AppColors.paidBg, fg: AppColors.paidText)
              else if (req.isExpired15Days)
                const _Pill(text: '15+ days old', bg: AppColors.dueBg, fg: AppColors.dueText)
              else
                _Pill(
                  text: '${req.daysRemaining}d left',
                  bg: AppColors.surfaceBg,
                  fg: AppColors.muted,
                ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            req.title,
            style: AppTypography.displayTitle(
              fontSize: 15.5,
              fontWeight: FontWeight.w500,
              color: AppColors.ink,
            ),
          ),
          if (req.budget.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              req.budget,
              style: AppTypography.uiText(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.forest,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            req.description,
            style: AppTypography.uiText(
              fontSize: 13,
              color: AppColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Posted by ${req.postedByName} · Site ${req.siteNo}${req.postedByRole == 'tenant' ? ' (Tenant)' : ''}',
            style: AppTypography.uiText(
              fontSize: 11.8,
              color: AppColors.forestSoft,
            ),
          ),

          // Neighbor Recommendations Section
          if (req.recommendations.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppColors.surfaceBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Neighbor Recommendations (${req.recommendations.length})',
                    style: AppTypography.uiText(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final rec in req.recommendations)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${rec.helperName} · ${rec.helperPhone}',
                                  style: AppTypography.uiText(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink,
                                  ),
                                ),
                                if (rec.note.isNotEmpty)
                                  Text(
                                    '“${rec.note}” — Site ${rec.siteNo}',
                                    style: AppTypography.uiText(
                                      fontSize: 11.5,
                                      color: AppColors.muted,
                                      height: 1.35,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => onCallRecommended(rec.helperPhone),
                            icon: const Icon(
                              Icons.call_outlined,
                              size: 18,
                              color: AppColors.forest,
                            ),
                            tooltip: 'Call helper',
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (req.isOpen)
                FilledButton.icon(
                  onPressed: onRecommend,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: const Icon(Icons.thumb_up_alt_outlined, size: 15),
                  label: const Text('Recommend'),
                ),
              if (req.contactPhone.isNotEmpty) ...[
                OutlinedButton.icon(
                  onPressed: onCall,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                  ),
                  icon: const Icon(Icons.call_outlined, size: 15),
                  label: const Text('Call'),
                ),
                OutlinedButton.icon(
                  onPressed: onWhatsApp,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                  ),
                  icon: const Icon(Icons.chat_outlined, size: 15),
                  label: const Text('WhatsApp'),
                ),
              ],
            ],
          ),
          if (isMine) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: onToggleFilled,
                  icon: Icon(
                    req.isFilled ? Icons.refresh_rounded : Icons.check_circle_outline,
                    size: 16,
                  ),
                  label: Text(req.isFilled ? 'Reopen' : 'Mark Filled'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Remove'),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 2),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onReport,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.muted,
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.flag_outlined, size: 15),
                label: const Text('Report'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LocalHelperCard extends StatelessWidget {
  final LocalHelper helper;
  final bool isMine;
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;
  final VoidCallback onVouch;
  final VoidCallback onDelete;

  const _LocalHelperCard({
    required this.helper,
    required this.isMine,
    required this.onCall,
    required this.onWhatsApp,
    required this.onVouch,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: AppDecorations.softCard(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: AppColors.chipBg,
                child: Text(
                  helper.name.isNotEmpty ? helper.name[0].toUpperCase() : 'H',
                  style: AppTypography.displayTitle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppColors.forest,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      helper.name,
                      style: AppTypography.displayTitle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      '${helper.category} · ${helper.phone}',
                      style: AppTypography.uiText(fontSize: 12.2, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              _Pill(
                text: helper.availability,
                bg: helper.isAvailableForWork ? AppColors.paidBg : AppColors.chipBg,
                fg: helper.isAvailableForWork ? AppColors.paidText : AppColors.forest,
              ),
            ],
          ),
          if (helper.experience.isNotEmpty) ...[
            const SizedBox(height: 9),
            Text(
              helper.experience,
              style: AppTypography.uiText(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.ink,
              ),
            ),
          ],
          if (helper.notes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              helper.notes,
              style: AppTypography.uiText(
                fontSize: 12.3,
                color: AppColors.muted,
                height: 1.38,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.verified_outlined, size: 15, color: AppColors.paidText),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Vouched by ${helper.vouchCount} neighbor${helper.vouchCount == 1 ? '' : 's'}'
                  '${helper.addedBySiteNo.isNotEmpty ? ' · Added by Site ${helper.addedBySiteNo}' : ''}',
                  style: AppTypography.uiText(
                    fontSize: 11.8,
                    color: AppColors.paidText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: onCall,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                ),
                icon: const Icon(Icons.call_outlined, size: 15),
                label: const Text('Call'),
              ),
              OutlinedButton.icon(
                onPressed: onWhatsApp,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                ),
                icon: const Icon(Icons.chat_outlined, size: 15),
                label: const Text('WhatsApp'),
              ),
              OutlinedButton.icon(
                onPressed: onVouch,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  backgroundColor: helper.iVouched ? AppColors.paidBg : null,
                ),
                icon: Icon(
                  helper.iVouched
                      ? Icons.thumb_up_alt_rounded
                      : Icons.thumb_up_off_alt_outlined,
                  size: 15,
                  color: AppColors.forest,
                ),
                label: Text(helper.iVouched ? 'Vouched (${helper.vouchCount})' : '+1 Vouch'),
              ),
              if (isMine)
                TextButton.icon(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Remove'),
                ),
            ],
          ),
        ],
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: AppTypography.uiText(
          fontSize: 10.8,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
