import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../data/mock_data.dart';
import '../providers/auth_provider.dart';
import '../providers/layout_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/notification_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/interactive_poll_card.dart';
import '../widgets/profile_avatar.dart';
import 'accounts_docs_screen.dart';
import 'association_screen.dart';
import 'bda_updates_screen.dart';
import 'community_market_screen.dart';
import 'helpful_numbers_screen.dart';
import 'layout_map_screen.dart';
import 'local_help_screen.dart';
import 'my_tenants_screen.dart';
import 'notice_detail_screen.dart';
import 'notices_screen.dart';
import 'notifications_screen.dart';
import 'polls_events_screen.dart';
import 'profile_screen.dart';
import 'property_board_screen.dart';
import 'register_complaint_screen.dart';

/// Home Dashboard for Arkavathi Layout 7th Block (BDA, Jakkur).
/// Features BDA Plot Hero card, Civic Services grid, Latest BDA Circular,
/// Live Interactive Poll, Community Marketplace, and Latest Association Notice.
class HomeScreen extends StatelessWidget {
  final ValueChanged<int> onSelectTab;

  const HomeScreen({super.key, required this.onSelectTab});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final resident = auth.resident;
    final layout = context.watch<LayoutProvider>();
    final loc = context.watch<LocaleProvider>();
    final unreadNotifications = context.watch<NotificationProvider>().unreadCount;
    final isOwner = auth.isOwner;
    final fullName = resident?.name ?? 'Raghavendra Rao';
    final firstName = fullName.split(' ').first;
    final siteNo = resident?.siteNo ?? '7B-218';
    final floorUnit = resident?.floorUnit ?? '';
    final validUntil = resident?.validUntil ?? '';
    final ownerName = resident?.ownerName ?? '';
    final pendingTenants = auth.pendingTenantCount;
    final plotDimension = (resident?.plotDimension ?? '').isNotEmpty
        ? resident!.plotDimension
        : '30 × 40 ft · BDA Plot';
    final plotStatus = isOwner
        ? ((resident?.plotStatus ?? '').isNotEmpty
            ? resident!.plotStatus
            : 'Verified Owner')
        : (floorUnit.isNotEmpty ? 'Tenant · $floorUnit' : 'Rental Tenant');

    final latestBda = layout.bdaUpdates.isNotEmpty
        ? layout.bdaUpdates.first
        : MockData.bdaUpdates.first;
    final notices = layout.notices;
    final latestNotice =
        notices.isNotEmpty ? notices.first : MockData.notices.first;

    final approvedListingsCount =
        layout.propertyListings.where((l) => l.isApproved).length;
    final availableItemsCount =
        layout.communityItems.where((i) => !i.isSold).length;
    final openHelpCount =
        layout.helpRequests.where((h) => h.isOpen && !h.isExpired15Days).length;
    final trustedHelpersCount = layout.localHelpers.length;
    final openPolls = layout.polls.where((p) => p.isOpen).toList();
    final openPollsCount = openPolls.length;
    final bdaCount = layout.bdaUpdates.length;
    final featuredPoll = openPolls.isNotEmpty
        ? openPolls.firstWhere((p) => !p.hasVoted, orElse: () => openPolls.first)
        : null;

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      body: Column(
        children: [
          BrandedHeader(
            title: LayoutMeta.shortName,
            subtitle: 'BDA Layout · Jakkur, North Bengaluru',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    );
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Icon(
                          Icons.notifications_outlined,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      if (unreadNotifications > 0)
                        Positioned(
                          top: -3,
                          right: -3,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            constraints: const BoxConstraints(minWidth: 18),
                            decoration: BoxDecoration(
                              color: AppColors.accentGold,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.forestHeader,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              unreadNotifications > 9
                                  ? '9+'
                                  : '$unreadNotifications',
                              textAlign: TextAlign.center,
                              style: AppTypography.uiText(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    );
                  },
                  child: (resident?.photoUrl ?? '').isNotEmpty
                      ? Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: ProfileAvatar(
                            photoUrl: resident!.photoUrl,
                            name: fullName,
                            size: 34,
                          ),
                        )
                      : Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                // Greeting row + English / ಕನ್ನಡ toggle
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          Text(
                            '${loc.t('hi')}, $firstName',
                            style: AppTypography.displayTitle(
                              fontSize: 22,
                              fontWeight: FontWeight.w500,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            '· ${loc.t('site')} $siteNo',
                            style: AppTypography.uiText(
                              fontSize: 14,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => loc.toggle(),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.chipBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.translate_rounded,
                              size: 14,
                              color: AppColors.forest,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              loc.isKannada ? 'EN' : 'ಕನ್ನಡ',
                              style: AppTypography.uiText(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.forest,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Hero Card: BDA Plot Overview (open layout — no mandatory dues)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.forestHeader, AppColors.forestSoft],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1E173054),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'BDA · Arkavathi Layout',
                              style: AppTypography.uiText(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentGold.withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              plotStatus,
                              style: AppTypography.uiText(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFFFFE5B8),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isOwner
                            ? 'Site $siteNo'
                            : 'Site $siteNo${floorUnit.isNotEmpty ? ' · $floorUnit' : ''}',
                        style: AppTypography.displayTitle(
                          fontSize: isOwner ? 26 : 22,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isOwner
                            ? plotDimension
                            : [
                                if (validUntil.isNotEmpty) 'Access valid till $validUntil',
                                if (ownerName.isNotEmpty) 'Owner: $ownerName',
                              ].join(' · '),
                        style: AppTypography.uiText(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.84),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => onSelectTab(1),
                              icon: const Icon(Icons.account_balance_outlined, size: 16),
                              label: const Text('BDA Circulars'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.forestHeader,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: isOwner
                                ? OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const MyTenantsScreen(),
                                      ),
                                    ),
                                    icon: const Icon(Icons.key_outlined, size: 16),
                                    label: Text(
                                      pendingTenants > 0
                                          ? 'Tenants ($pendingTenants)'
                                          : 'My Tenants',
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: BorderSide(
                                        color: Colors.white.withValues(alpha: 0.55),
                                      ),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                    ),
                                  )
                                : OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const RegisterComplaintScreen(),
                                      ),
                                    ),
                                    icon: const Icon(Icons.add_alert_outlined, size: 16),
                                    label: const Text('Report Issue'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: BorderSide(
                                        color: Colors.white.withValues(alpha: 0.55),
                                      ),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Section 1: Civic & Layout Services (6-card clean grid — NO Gate Pass / Paid List)
                Text(
                  loc.t('quick_services'),
                  style: AppTypography.displayTitle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.05,
                  children: [
                    _QuickActionCard(
                      icon: Icons.account_balance_outlined,
                      label: loc.t('bda_short'),
                      badge: bdaCount > 0 ? '$bdaCount' : null,
                      onTap: () => onSelectTab(1),
                    ),
                    _QuickActionCard(
                      icon: Icons.report_problem_outlined,
                      label: loc.t('civic_issues'),
                      onTap: () => onSelectTab(2),
                    ),
                    _QuickActionCard(
                      icon: Icons.poll_outlined,
                      label: loc.t('polls_short'),
                      badge: openPollsCount > 0 ? '$openPollsCount' : null,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PollsEventsScreen(),
                        ),
                      ),
                    ),
                    if (isOwner)
                      _QuickActionCard(
                        icon: Icons.folder_copy_outlined,
                        label: loc.t('docs_short'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AccountsDocsScreen(),
                          ),
                        ),
                      )
                    else
                      _QuickActionCard(
                        icon: Icons.campaign_outlined,
                        label: loc.t('notices'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const NoticesScreen(),
                          ),
                        ),
                      ),
                    _QuickActionCard(
                      icon: Icons.phone_in_talk_outlined,
                      label: loc.t('numbers'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const HelpfulNumbersScreen(),
                        ),
                      ),
                    ),
                    _QuickActionCard(
                      icon: Icons.map_outlined,
                      label: loc.t('block_map'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const LayoutMapScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Section 2: Latest BDA Notification Highlight
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      loc.t('latest_bda'),
                      style: AppTypography.displayTitle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    TextButton(
                      onPressed: () => onSelectTab(1),
                      child: Text(
                        loc.t('view_all'),
                        style: AppTypography.uiText(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.forest,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  decoration: AppDecorations.softCard(radius: 16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BdaUpdateDetailScreen(update: latestBda),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.chipBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.account_balance_outlined,
                              color: AppColors.forest,
                              size: 23,
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  latestBda.category,
                                  style: AppTypography.uiText(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.accentGold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  latestBda.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.displayTitle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${latestBda.circularNo} · ${latestBda.issuedDate}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.uiText(
                                    fontSize: 11.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Section 3: Live Interactive Poll
                if (featuredPoll != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        loc.t('live_poll'),
                        style: AppTypography.displayTitle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColors.ink,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const PollsEventsScreen(),
                          ),
                        ),
                        child: Text(
                          loc.t('all_polls'),
                          style: AppTypography.uiText(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.forest,
                          ),
                        ),
                      ),
                    ],
                  ),
                  HomeQuickPollCard(
                    poll: featuredPoll,
                    canVote: isOwner,
                    onCastVote: (pollId, optionIndex, comment) async {
                      final auth = context.read<AuthProvider>();
                      final ok = await context.read<LayoutProvider>().votePoll(
                        pollId: pollId,
                        optionIndex: optionIndex,
                        comment: comment,
                        token: auth.token,
                        localSiteNo: siteNo,
                        localResidentName: fullName,
                      );
                      if (context.mounted && ok) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Site vote recorded — live results unlocked!'),
                          ),
                        );
                      }
                      return ok;
                    },
                    onOpenAllPolls: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PollsEventsScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],

                // Section 4: Community Marketplace (Rent & Sell BDA Sites + Buy & Sell)
                Text(
                  loc.t('community_boards'),
                  style: AppTypography.displayTitle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _HighlightBoardCard(
                        icon: Icons.home_work_outlined,
                        title: loc.t('rent_sell_short'),
                        subtitle: 'BDA plots & floors\n$approvedListingsCount verified live',
                        accentBg: AppColors.dueBg,
                        accentColor: AppColors.dueText,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const PropertyBoardScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _HighlightBoardCard(
                        icon: Icons.storefront_outlined,
                        title: loc.t('buy_sell_short'),
                        subtitle: 'Tiles, cycles & more\n$availableItemsCount neighbor items',
                        accentBg: AppColors.chipBg,
                        accentColor: AppColors.forest,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CommunityMarketScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Full-width Local Help & Jobs Banner Card
                Container(
                  decoration: AppDecorations.softCard(radius: 16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const LocalHelpScreen(),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.paidBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.handyman_outlined,
                              color: AppColors.paidText,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  loc.t('local_help'),
                                  style: AppTypography.displayTitle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Plumbers, nannies, cooks & drivers · $openHelpCount open · $trustedHelpersCount vouched',
                                  style: AppTypography.uiText(
                                    fontSize: 12,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Section 5: Latest Block 7 Association Notice
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      loc.t('latest_notice'),
                      style: AppTypography.displayTitle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const NoticesScreen(),
                        ),
                      ),
                      child: Text(
                        loc.t('view_all'),
                        style: AppTypography.uiText(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.forest,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  decoration: AppDecorations.softCard(radius: 16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => NoticeDetailScreen(notice: latestNotice),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.paidBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.campaign_outlined,
                              color: AppColors.paidText,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  latestNotice.title,
                                  style: AppTypography.displayTitle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  latestNotice.summary,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.uiText(
                                    fontSize: 12.5,
                                    color: AppColors.muted,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  latestNotice.date,
                                  style: AppTypography.uiText(
                                    fontSize: 11.5,
                                    color: AppColors.forestSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AssociationScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.groups_outlined, size: 16),
                    label: Text(
                      'About Arkavathi Residents Association',
                      style: AppTypography.uiText(
                        fontSize: 12.5,
                        color: AppColors.forest,
                      ),
                    ),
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

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? badge;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppDecorations.softCard(radius: 16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.chipBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: AppColors.forest, size: 22),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.uiText(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (badge != null)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.accentGold,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: AppTypography.uiText(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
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

class _HighlightBoardCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentBg;
  final Color accentColor;
  final VoidCallback onTap;

  const _HighlightBoardCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentBg,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppDecorations.softCard(radius: 16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accentBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: accentColor, size: 21),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: AppTypography.displayTitle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: AppTypography.uiText(
                  fontSize: 11.8,
                  color: AppColors.muted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
