import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/notification_provider.dart';
import '../theme/app_theme.dart';
import 'bda_updates_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'my_complaints_screen.dart';

class MainShell extends StatefulWidget {
  final int initialIndex;

  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final token = context.read<AuthProvider>().token;
      context.read<NotificationProvider>().loadNotifications(token: token);
    });
  }

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onSelectTab: _switchTab),
      const BdaUpdatesScreen(showBack: false),
      const MyComplaintsScreen(showBack: false),
      const MoreScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: _ArkavathiBottomBar(
        currentIndex: _currentIndex,
        onSelect: _switchTab,
      ),
    );
  }
}

class _ArkavathiBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;

  const _ArkavathiBottomBar({
    required this.currentIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<LocaleProvider>();
    final notifs = context.watch<NotificationProvider>();
    final items = [
      (Icons.home_outlined, Icons.home_rounded, loc.t('home'), 0),
      (Icons.account_balance_outlined, Icons.account_balance_rounded, loc.t('bda_short'), notifs.unreadBdaCount),
      (Icons.report_problem_outlined, Icons.report_problem_rounded, loc.t('civic_issues'), notifs.unreadComplaintCount),
      (Icons.grid_view_outlined, Icons.grid_view_rounded, loc.t('more'), 0),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A173054),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onSelect(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 3,
                          width: currentIndex == i ? 42 : 0,
                          decoration: BoxDecoration(
                            color: AppColors.forest,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const Spacer(),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              currentIndex == i ? items[i].$2 : items[i].$1,
                              size: 23,
                              color: currentIndex == i
                                  ? AppColors.forest
                                  : AppColors.muted,
                            ),
                            if (items[i].$4 > 0)
                              Positioned(
                                top: -2,
                                right: -4,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.accentGold,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          items[i].$3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.uiText(
                            fontSize: 11.2,
                            fontWeight: currentIndex == i
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: currentIndex == i
                                ? AppColors.forest
                                : AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
