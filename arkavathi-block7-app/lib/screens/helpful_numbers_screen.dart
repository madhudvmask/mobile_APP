import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/layout_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/call_chip_button.dart';

/// Exact Helpful numbers screen matching approved PDF 10-helpful-numbers.
class HelpfulNumbersScreen extends StatelessWidget {
  const HelpfulNumbersScreen({super.key});

  IconData _quickIcon(String role) {
    final lower = role.toLowerCase();
    if (lower.contains('water')) return Icons.water_drop_outlined;
    if (lower.contains('security')) return Icons.verified_user_outlined;
    return Icons.person_outline;
  }

  IconData _serviceIcon(String id) {
    switch (id) {
      case 'garbage':
        return Icons.delete_outline_rounded;
      case 'bescom':
        return Icons.bolt_outlined;
      case 'panchayat':
        return Icons.account_balance_outlined;
      default:
        return Icons.support_agent_outlined;
    }
  }

  IconData _emergencyIcon(String role) {
    final lower = role.toLowerCase();
    if (lower.contains('police')) return Icons.local_police_outlined;
    if (lower.contains('fire')) return Icons.local_fire_department_outlined;
    if (lower.contains('ambulance')) return Icons.medical_services_outlined;
    return Icons.local_hospital_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.forest,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.forest),
        title: Text(
          'Helpful numbers',
          style: AppTypography.uiText(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.forest,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          const Center(
            child: ArkavathiBrandLockup(filledGlyph: true, titleSize: 22),
          ),
          const SizedBox(height: 20),

          // Quick call
          const _SectionHeader(
            icon: Icons.phone_in_talk_outlined,
            title: 'Quick call',
          ),
          ...context.watch<LayoutProvider>().quickContacts.map(
            (c) => _ContactRow(
              icon: _quickIcon(c.role),
              title: c.role,
              trailing: CallChipButton(phone: c.phone),
            ),
          ),
          const SizedBox(height: 18),

          // Services
          const _SectionHeader(
            icon: Icons.work_outline_rounded,
            title: 'Services',
          ),
          ...context
              .watch<LayoutProvider>()
              .services
              .where((s) => s.id != 'security')
              .map(
                (s) => _ContactRow(
                  icon: _serviceIcon(s.id),
                  title: s.title,
                  trailing: CallChipButton(phone: s.phone ?? ''),
                ),
              ),
          const SizedBox(height: 18),

          // Emergency
          const _SectionHeader(
            icon: Icons.emergency_outlined,
            title: 'Emergency',
          ),
          ...context.watch<LayoutProvider>().emergencyContacts.take(4).map(
                (e) => _ContactRow(
                  icon: _emergencyIcon(e.role),
                  title: e.role,
                  trailing: CallChipButton(phone: e.phone, label: e.phone),
                ),
              ),
          const SizedBox(height: 26),

          // Footer note matching PDF 10-helpful-numbers
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 18,
                color: AppColors.forest,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'These civic & emergency numbers are provided for Arkavathi Layout (BDA) plot owners & residents.',
                  style: AppTypography.uiText(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              color: AppColors.chipBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: AppColors.forest),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: AppTypography.uiText(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.forest,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget trailing;

  const _ContactRow({
    required this.icon,
    required this.title,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.chipBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: AppColors.forest),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.uiText(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
              ),
              trailing,
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
      ],
    );
  }
}
