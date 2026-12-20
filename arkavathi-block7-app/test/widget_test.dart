import 'package:arkavathi_block7/main.dart';
import 'package:arkavathi_block7/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() {
    ApiService.disableNetwork = true;
  });

  testWidgets('Arkavathi Connect Landing -> Home -> BDA Updates tab & no Gate Pass / Paid List', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ArkavathiBlock7App());
    await tester.pumpAndSettle();

    expect(find.text('Arkavathi Connect'), findsOneWidget);
    expect(find.text('BDA Planned Layout · North Bengaluru'), findsOneWidget);

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Sign in'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Hi, Raghavendra'), findsOneWidget);
    expect(find.textContaining('7B-218'), findsWidgets);
    expect(find.text('Gate Pass'), findsNothing);
    expect(find.text('Paid list'), findsNothing);

    // Switch to BDA Updates bottom tab
    await tester.tap(find.text('BDA Alerts').last);
    await tester.pumpAndSettle();

    expect(find.text('Layout Civic Infra Tracker'), findsOneWidget);
    expect(
      find.textContaining('BBMP e-Khata & A-Khata Transition Camp'),
      findsOneWidget,
    );

    // Open BDA circular details
    await tester.tap(find.textContaining('BBMP e-Khata & A-Khata Transition Camp'));
    await tester.pumpAndSettle();
    expect(find.text('BDA Notification'), findsOneWidget);
    expect(find.text('Open Official BDA / Civic Portal'), findsOneWidget);
  });

  testWidgets('Interactive Polls flow works for Arkavathi Block 7', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ArkavathiBlock7App());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sign in'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Polls'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Polls'));
    await tester.pumpAndSettle();

    expect(find.text('Your Plot, Your Voice'), findsOneWidget);
    expect(
      find.text('Tap an option below to vote & reveal live results.'),
      findsWidgets,
    );

    await tester.scrollUntilVisible(
      find.text('Speed up Cauvery Stage V connections'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speed up Cauvery Stage V connections'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Cast Site Vote'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cast Site Vote'));
    await tester.pumpAndSettle();

    expect(find.text('Your vote'), findsWidgets);
  });

  testWidgets('Owner can manage & approve pending Rental Tenants', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ArkavathiBlock7App());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sign in'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    // Owner 7B-218 has 1 pending tenant (Vikram Shetty) -> Hero CTA says Tenants (1)
    expect(find.text('Tenants (1)'), findsOneWidget);
    await tester.tap(find.text('Tenants (1)'));
    await tester.pumpAndSettle();

    expect(find.text('My Tenants'), findsOneWidget);
    expect(find.text('Vikram Shetty'), findsOneWidget);
    expect(find.text('Priya Nair'), findsOneWidget);

    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Vikram Shetty approved'), findsOneWidget);
  });

  testWidgets('Rental Tenant signs in via mobile, sees View-Only polls & no Owner-only controls', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ArkavathiBlock7App());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    // Enter Tenant mobile number (9880112233)
    await tester.enterText(find.byType(TextFormField).first, '9880112233');
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Sign in'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    // Tenant Arun Prakash at Site 7B-402 · 1st Floor
    expect(find.text('Hi, Arun'), findsOneWidget);
    expect(find.textContaining('Site 7B-402 · 1st Floor'), findsOneWidget);
    expect(find.text('My Tenants'), findsNothing);

    // Polls are View-Only for Tenants
    await tester.scrollUntilVisible(
      find.text('Polls'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Polls'));
    await tester.pumpAndSettle();

    expect(
      find.text('View-only · 1 vote per BDA site (verified Plot Owners only).'),
      findsWidgets,
    );
    expect(find.text('Cast Site Vote'), findsNothing);
  });

  testWidgets('More -> About Arkavathi Layout opens Then & Now gallery, history, amenities & nearby places', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ArkavathiBlock7App());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sign in'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    // Go to More tab
    await tester.tap(find.text('More').last);
    await tester.pumpAndSettle();

    expect(find.text('About Arkavathi Layout'), findsOneWidget);
    await tester.tap(find.text('About Arkavathi Layout'));
    await tester.pumpAndSettle();

    expect(find.text('Then & Now Gallery'), findsOneWidget);
    expect(find.text('THEN · ~2008'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('History & Milestones'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('History & Milestones'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Nearby Places & Connectivity'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Nearby Places & Connectivity'), findsOneWidget);
  });

  testWidgets('Local Help & Jobs works with Need Help tab + Trusted Helpers vouching', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ArkavathiBlock7App());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sign in'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    // Open Local Help & Jobs from Home Marketplace section
    await tester.scrollUntilVisible(
      find.text('Local Help & Jobs'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Local Help & Jobs'));
    await tester.pumpAndSettle();

    expect(find.text('Need Help / Jobs'), findsOneWidget);
    expect(find.text('Trusted Helpers'), findsOneWidget);
    expect(find.textContaining('Need Reliable Nanny'), findsOneWidget);

    // Switch to Trusted Helpers tab and +1 Vouch
    await tester.tap(find.text('Trusted Helpers'));
    await tester.pumpAndSettle();

    expect(find.text('Raju (Jakkur Plumbing Works)'), findsOneWidget);
    await tester.tap(find.text('+1 Vouch').first);
    await tester.pumpAndSettle();

    expect(find.text('Vouched (5)'), findsOneWidget);
  });

  testWidgets('Notification Center opens from Home bell icon and marks alerts read', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ArkavathiBlock7App());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sign in'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    // Tap bell icon in Home header
    await tester.tap(find.byIcon(Icons.notifications_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Mark all read'), findsOneWidget);
    expect(find.textContaining('BDA & BBMP e-Khata Help Camp'), findsOneWidget);

    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(find.text('Unread (0)'), findsOneWidget);
  });
}
