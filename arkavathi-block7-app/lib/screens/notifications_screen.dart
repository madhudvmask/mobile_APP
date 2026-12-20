import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/app_notification.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../theme/app_theme.dart';
import 'accounts_docs_screen.dart';
import 'bda_updates_screen.dart';
import 'local_help_screen.dart';
import 'my_complaints_screen.dart';
import 'my_tenants_screen.dart';
import 'notices_screen.dart';
import 'polls_events_screen.dart';
import 'property_board_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final token = context.read<AuthProvider>().token;
      context.read<NotificationProvider>().loadNotifications(token: token);
    });
  }

  List<AppNotification> _filtered(List<AppNotification> all) {
    switch (_filter) {
      case 'unread':
        return all.where((n) => !n.isRead).toList();
      case 'civic':
        return all
            .where((n) => ['notice', 'bda', 'broadcast', 'event', 'poll'].contains(n.category))
            .toList();
      case 'personal':
        return all
            .where((n) => ['complaint', 'tenant', 'payment', 'listing', 'help'].contains(n.category))
            .toList();
      default:
        return all;
    }
  }

  void _openDestination(BuildContext context, AppNotification item) {
    final token = context.read<AuthProvider>().token;
    context.read<NotificationProvider>().markRead(item.id, token: token);

    Widget? target;
    switch (item.route.toLowerCase()) {
      case 'notices':
        target = const NoticesScreen();
        break;
      case 'bda':
        target = const BdaUpdatesScreen(showBack: true);
        break;
      case 'polls':
      case 'events':
        target = const PollsEventsScreen();
        break;
      case 'complaints':
        target = const MyComplaintsScreen(showBack: true);
        break;
      case 'tenants':
        target = const MyTenantsScreen();
        break;
      case 'accounts':
        target = const AccountsDocsScreen();
        break;
      case 'listings':
        target = const PropertyBoardScreen();
        break;
      case 'help':
        target = const LocalHelpScreen();
        break;
      default:
        target = null;
    }

    if (target != null) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => target!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final notifProvider = context.watch<NotificationProvider>();
    final all = notifProvider.notifications;
    final items = _filtered(all);
    final unread = notifProvider.unreadCount;

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () => notifProvider.markAllRead(token: auth.token),
              child: Text(
                'Mark all read',
                style: AppTypography.uiText(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                _FilterChip(
                  label: 'All (${all.length})',
                  selected: _filter == 'all',
                  onTap: () => setState(() => _filter = 'all'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Unread ($unread)',
                  selected: _filter == 'unread',
                  onTap: () => setState(() => _filter = 'unread'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Notices & BDA',
                  selected: _filter == 'civic',
                  onTap: () => setState(() => _filter = 'civic'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'My Updates',
                  selected: _filter == 'personal',
                  onTap: () => setState(() => _filter = 'personal'),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.forest,
              onRefresh: () => notifProvider.loadNotifications(token: auth.token),
              child: notifProvider.loading && all.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : items.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 90),
                            Icon(
                              Icons.notifications_none_rounded,
                              size: 56,
                              color: AppColors.muted.withValues(alpha: 0.45),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _filter == 'unread'
                                  ? 'You are all caught up!'
                                  : 'No notifications yet',
                              textAlign: TextAlign.center,
                              style: AppTypography.displayTitle(
                                fontSize: 18,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Alerts for notices, BDA circulars, polls, complaints,\nand tenant requests will appear here.',
                              textAlign: TextAlign.center,
                              style: AppTypography.uiText(
                                fontSize: 13,
                                color: AppColors.muted,
                                height: 1.45,
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return _NotificationCard(
                              item: item,
                              onTap: () => _openDestination(context, item),
                            );
                          },
                        ),
            ),
          ),
        ],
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.forest : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.forest : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.uiText(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification item;
  final VoidCallback onTap;

  const _NotificationCard({required this.item, required this.onTap});

  (IconData, Color, Color) _categoryVisuals() {
    switch (item.category.toLowerCase()) {
      case 'bda':
        return (Icons.account_balance_outlined, AppColors.forest, AppColors.chipBg);
      case 'complaint':
        return (Icons.report_problem_outlined, AppColors.dueText, AppColors.dueBg);
      case 'poll':
        return (Icons.how_to_vote_outlined, const Color(0xFF4A3FA8), const Color(0xFFEDEBFB));
      case 'event':
        return (Icons.event_available_outlined, AppColors.paidText, AppColors.paidBg);
      case 'tenant':
        return (Icons.key_outlined, AppColors.forestSoft, AppColors.chipBg);
      case 'payment':
        return (Icons.receipt_long_outlined, AppColors.paidText, AppColors.paidBg);
      case 'listing':
        return (Icons.home_work_outlined, AppColors.forest, AppColors.chipBg);
      case 'help':
        return (Icons.handshake_outlined, AppColors.accentGold, AppColors.dueBg);
      case 'broadcast':
        return (Icons.notifications_active_outlined, AppColors.danger, const Color(0xFFFDECEC));
      default:
        return (Icons.campaign_outlined, AppColors.forest, AppColors.chipBg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (icon, iconColor, iconBg) = _categoryVisuals();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: AppDecorations.softCard(
          radius: 16,
          color: item.isRead ? Colors.white : const Color(0xFFF2F6FD),
          borderColor: item.isRead
              ? AppColors.border
              : AppColors.forestSoft.withValues(alpha: 0.4),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: AppTypography.uiText(
                            fontSize: 14,
                            fontWeight: item.isRead ? FontWeight.w500 : FontWeight.w700,
                            color: AppColors.ink,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (!item.isRead)
                        Container(
                          width: 9,
                          height: 9,
                          margin: const EdgeInsets.only(top: 5),
                          decoration: const BoxDecoration(
                            color: AppColors.forest,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item.body,
                    style: AppTypography.uiText(
                      fontSize: 13,
                      color: AppColors.muted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (item.isUrgent) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDECEC),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'URGENT',
                            style: AppTypography.uiText(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        item.relativeTime,
                        style: AppTypography.uiText(
                          fontSize: 11.5,
                          color: AppColors.muted,
                        ),
                      ),
                      if (item.route.isNotEmpty) ...[
                        const Spacer(),
                        Text(
                          'Open →',
                          style: AppTypography.uiText(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.forest,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
