import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'data/mock_data.dart';
import 'providers/auth_provider.dart';
import 'providers/complaint_provider.dart';
import 'providers/layout_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/accounts_docs_screen.dart';
import 'screens/bda_updates_screen.dart';
import 'screens/local_help_screen.dart';
import 'screens/my_complaints_screen.dart';
import 'screens/my_tenants_screen.dart';
import 'screens/notices_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/polls_events_screen.dart';
import 'screens/property_board_screen.dart';
import 'screens/splash_screen.dart';
import 'services/push_notification_service.dart';
import 'theme/app_theme.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ArkavathiBlock7App());
}

class ArkavathiBlock7App extends StatefulWidget {
  const ArkavathiBlock7App({super.key});

  @override
  State<ArkavathiBlock7App> createState() => _ArkavathiBlock7AppState();
}

class _ArkavathiBlock7AppState extends State<ArkavathiBlock7App> {
  final AuthProvider _authProvider = AuthProvider();
  final ComplaintProvider _complaintProvider = ComplaintProvider();
  final LayoutProvider _layoutProvider = LayoutProvider();
  final LocaleProvider _localeProvider = LocaleProvider();
  final NotificationProvider _notificationProvider = NotificationProvider();

  @override
  void initState() {
    super.initState();
    PushNotificationService.instance.initialize(
      onForegroundMessage: () {
        _notificationProvider.loadNotifications(token: _authProvider.token);
      },
      onNotificationTap: _handlePushDeepLink,
    );
  }

  void _handlePushDeepLink(String route) {
    final nav = appNavigatorKey.currentState;
    if (nav == null || !_authProvider.isLoggedIn) return;
    Widget target;
    switch (route.toLowerCase()) {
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
        target = const NotificationsScreen();
    }
    nav.push(MaterialPageRoute(builder: (_) => target));
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _authProvider),
        ChangeNotifierProvider.value(value: _complaintProvider),
        ChangeNotifierProvider.value(value: _layoutProvider),
        ChangeNotifierProvider.value(value: _localeProvider),
        ChangeNotifierProvider.value(value: _notificationProvider),
      ],
      child: MaterialApp(
        navigatorKey: appNavigatorKey,
        title: LayoutMeta.shortName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const SplashScreen(),
      ),
    );
  }
}
