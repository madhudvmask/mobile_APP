import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class TermsScreen extends StatefulWidget {
  final bool requireAccept;

  const TermsScreen({super.key, this.requireAccept = false});

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _hasReachedEnd = false;

  static const List<({String title, String body})> _clauses = [
    (
      title: '1. Verified Residents Only',
      body:
          'This app is exclusively for verified BDA site owners and residents of Arkavathi Layout (North Bengaluru). All new registrations require Association Admin approval before login.',
    ),
    (
      title: '2. Accurate Information & Privacy',
      body:
          'You agree to provide accurate plot and contact details. Your Site No., Name, Plot Status, and Payment Status are visible to verified layout members for association transparency and communication.',
    ),
    (
      title: '3. Maintenance Payments & Receipts',
      body:
          'Maintenance fees are paid directly to the Association’s official UPI ID or SBI bank account. Official PDF receipts are issued only after verification by the Treasurer.',
    ),
    (
      title: '4. Rent & Sell / Community Buy & Sell',
      body:
          'Marketplace boards are for direct neighbor-to-neighbor use only. The Association charges zero brokerage and is not liable for pricing, item quality, legal title, or disputes between parties.',
    ),
    (
      title: '5. Respectful Conduct & Moderation',
      body:
          'No spam, broker listings, or abusive content. The Association Committee may edit, reject, or remove any listing or suspend accounts that misuse the platform.',
    ),
    (
      title: '6. Data & Account Deletion',
      body:
          'Your data is stored securely by the Association and never sold to third parties. You can permanently delete your account anytime inside the app via Profile → Delete Account, or contact the Association Secretary for assistance.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_checkScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkScroll());
  }

  void _checkScroll() {
    if (!_scrollController.hasClients || _hasReachedEnd) return;
    final pos = _scrollController.position;
    if (pos.maxScrollExtent <= 24 || pos.pixels >= pos.maxScrollExtent - 24) {
      setState(() => _hasReachedEnd = true);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_checkScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        title: const Text('Terms & Privacy'),
      ),
      bottomNavigationBar: widget.requireAccept
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_hasReachedEnd)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Please scroll to the bottom to read all terms before continuing.',
                          textAlign: TextAlign.center,
                          style: AppTypography.uiText(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.dueText,
                          ),
                        ),
                      ),
                    FilledButton.icon(
                      onPressed: _hasReachedEnd
                          ? () => Navigator.of(context).pop(true)
                          : null,
                      icon: const Icon(Icons.check_circle_outline, size: 19),
                      label: const Text('I Have Read & Agree'),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.paidBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.forest.withValues(alpha: 0.18),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Arkavathi Connect · Residents Association',
                  style: AppTypography.uiText(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Simple Terms of Use & Resident Privacy Notice',
                  style: AppTypography.uiText(
                    fontSize: 12.5,
                    color: AppColors.forestSoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ..._clauses.map(
            (c) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(15),
              decoration: AppDecorations.softCard(radius: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.title,
                    style: AppTypography.uiText(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    c.body,
                    style: AppTypography.uiText(
                      fontSize: 13.5,
                      height: 1.45,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () async {
              final uri = Uri.tryParse('${ApiService.serverOrigin}/privacy');
              if (uri != null) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            icon: const Icon(Icons.privacy_tip_outlined, size: 18),
            label: const Text('View Online Privacy Policy'),
          ),
          const SizedBox(height: 10),
          Text(
            'Questions? Contact the Association Secretary via the Helpful Numbers or Association screen.',
            textAlign: TextAlign.center,
            style: AppTypography.uiText(
              fontSize: 12,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
