import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../data/mock_data.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/notification_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import 'about_layout_screen.dart';
import 'accounts_docs_screen.dart';
import 'association_screen.dart';
import 'bda_updates_screen.dart';
import 'community_market_screen.dart';
import 'helpful_numbers_screen.dart';
import 'layout_map_screen.dart';
import 'local_help_screen.dart';
import 'my_complaints_screen.dart';
import 'my_tenants_screen.dart';
import 'notices_screen.dart';
import 'notifications_screen.dart';
import 'polls_events_screen.dart';
import 'profile_screen.dart';
import 'property_board_screen.dart';
import 'register_complaint_screen.dart';
import 'rules_screen.dart';
import 'splash_screen.dart';
import 'terms_screen.dart';

/// More menu tailored for Arkavathi Layout 7th Block (BDA, Jakkur).
/// Clean open-layout navigation (no Gate Pass, no Paid List).
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _logout(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    context.read<NotificationProvider>().clearOnLogout(token: token);
    auth.signOut();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SplashScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<LocaleProvider>();
    final auth = context.watch<AuthProvider>();
    final unreadNotifications = context.watch<NotificationProvider>().unreadCount;
    final resident = auth.resident;
    final isOwner = auth.isOwner;
    final pendingTenants = auth.pendingTenantCount;
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.forestHeader, AppColors.forest],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loc.t('more'),
                      style: AppTypography.displayTitle(
                        fontSize: 23,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const ArkavathiCivicGlyph(
                          size: 32,
                          color: Color(0xFFBBD3EE),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ARKAVATHI CONNECT',
                                style: AppTypography.displayTitle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                  letterSpacing: 1.5,
                                ),
                              ),
                              Text(
                                resident != null
                                    ? '${resident.roleBadgeLabel} · Site ${resident.siteNo}'
                                    : LayoutMeta.tagline.toUpperCase(),
                                style: AppTypography.uiText(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFFAEC7E6),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                // Language Switcher Card
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: AppDecorations.softCard(radius: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.translate_rounded, color: AppColors.forest, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          loc.t('language'),
                          style: AppTypography.uiText(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      ChoiceChip(
                        label: Text(loc.t('english')),
                        selected: !loc.isKannada,
                        onSelected: (_) => loc.setKannada(false),
                        selectedColor: AppColors.chipBg,
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: Text(loc.t('kannada')),
                        selected: loc.isKannada,
                        onSelected: (_) => loc.setKannada(true),
                        selectedColor: AppColors.chipBg,
                      ),
                    ],
                  ),
                ),

                Container(
                  decoration: AppDecorations.softCard(radius: 18),
                  child: Column(
                    children: [
                      _MenuRow(
                        icon: Icons.notifications_outlined,
                        title: loc.t('notifications'),
                        badge: unreadNotifications > 0
                            ? '$unreadNotifications unread'
                            : null,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const NotificationsScreen(),
                          ),
                        ),
                      ),
                      const _RowDivider(),
                      if (isOwner) ...[
                        _MenuRow(
                          icon: Icons.key_outlined,
                          title: loc.t('my_tenants'),
                          badge: pendingTenants > 0 ? '$pendingTenants pending' : null,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const MyTenantsScreen()),
                          ),
                        ),
                        const _RowDivider(),
                      ],
                      _MenuRow(
                        icon: Icons.history_edu_outlined,
                        title: loc.t('about_layout'),
                        badge: 'Then & Now',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AboutLayoutScreen(),
                          ),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.account_balance_outlined,
                        title: loc.t('bda_updates'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const BdaUpdatesScreen(showBack: true),
                          ),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.campaign_outlined,
                        title: loc.t('notices'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const NoticesScreen()),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.groups_outlined,
                        title: loc.t('association'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AssociationScreen()),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.phone_in_talk_outlined,
                        title: loc.t('helpful_numbers'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const HelpfulNumbersScreen()),
                        ),
                      ),
                      if (isOwner) ...[
                        const _RowDivider(),
                        _MenuRow(
                          icon: Icons.folder_copy_outlined,
                          title: loc.t('docs_guides'),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const AccountsDocsScreen()),
                          ),
                        ),
                      ],
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.poll_outlined,
                        title: loc.t('polls_events'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const PollsEventsScreen()),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.home_work_outlined,
                        title: loc.t('rent_sell'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const PropertyBoardScreen()),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.storefront_outlined,
                        title: loc.t('buy_sell'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const CommunityMarketScreen()),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.handyman_outlined,
                        title: loc.t('local_help'),
                        badge: 'New',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const LocalHelpScreen()),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.add_alert_outlined,
                        title: loc.t('register_complaint'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const RegisterComplaintScreen()),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.assignment_outlined,
                        title: loc.t('civic_issues'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const MyComplaintsScreen()),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.gavel_outlined,
                        title: loc.t('civic_guidelines'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const RulesScreen()),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.map_outlined,
                        title: loc.t('block_map'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const LayoutMapScreen()),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.person_outline_rounded,
                        title: loc.t('my_profile'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ProfileScreen()),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.description_outlined,
                        title: loc.t('terms_privacy'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const TermsScreen()),
                        ),
                      ),
                      const _RowDivider(),
                      _MenuRow(
                        icon: Icons.logout_rounded,
                        title: loc.t('logout'),
                        isDestructive: true,
                        onTap: () => _logout(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? badge;
  final VoidCallback onTap;
  final bool isDestructive;

  const _MenuRow({
    required this.icon,
    required this.title,
    this.badge,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = isDestructive ? AppColors.danger : AppColors.ink;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Icon(
              icon,
              size: 21,
              color: isDestructive ? AppColors.danger : AppColors.forest,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: AppTypography.uiText(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: fg,
                ),
              ),
            ),
            if (badge != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.dueBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge!,
                  style: AppTypography.uiText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.dueText,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: isDestructive
                  ? AppColors.danger.withValues(alpha: 0.7)
                  : AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      indent: 50,
      endIndent: 16,
      color: AppColors.border,
    );
  }
}
