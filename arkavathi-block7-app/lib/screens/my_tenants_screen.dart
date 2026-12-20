import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/tenant_record.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

/// Owner-only screen to approve, add, renew, or revoke Rental Tenants
/// linked to the Owner's BDA 7th Block site.
class MyTenantsScreen extends StatefulWidget {
  const MyTenantsScreen({super.key});

  @override
  State<MyTenantsScreen> createState() => _MyTenantsScreenState();
}

class _MyTenantsScreenState extends State<MyTenantsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthProvider>().loadMyTenants();
    });
  }

  Future<void> _callTenant(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: digits);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _updateStatus(
    TenantRecord tenant, {
    String? approvalStatus,
    bool renew = false,
  }) async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateTenantStatus(
      tenantId: tenant.id,
      approvalStatus: approvalStatus,
      renew: renew,
    );
    if (!mounted) return;
    final label = renew
        ? 'Lease renewed (+11 months) for ${tenant.name}'
        : approvalStatus == 'Approved'
            ? '${tenant.name} approved — tenant can now sign in'
            : approvalStatus == 'Vacated'
                ? '${tenant.name} marked Vacated — app access revoked'
                : 'Request declined for ${tenant.name}';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? label : 'Could not update tenant right now.')),
    );
  }

  void _openAddTenantSheet() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final floorCtrl = TextEditingController();
    final vehicleCtrl = TextEditingController();
    final familyCtrl = TextEditingController();
    final passwordCtrl = TextEditingController(
      text: kReleaseMode ? '' : '123456',
    );
    final formKey = GlobalKey<FormState>();
    bool submitting = false;
    final siteNo = context.read<AuthProvider>().resident?.siteNo ?? '7B-218';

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
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add Rental Tenant',
                    style: AppTypography.displayTitle(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tenant will be linked to Site $siteNo and auto-approved immediately for 11 months. They sign in with their mobile number.',
                    style: AppTypography.uiText(
                      fontSize: 12.5,
                      color: AppColors.muted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Tenant full name *',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Enter tenant name' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: '10-digit Mobile (Tenant Login ID) *',
                      hintText: 'e.g. 9880112266',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (v) {
                      final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                      return d.length < 10 ? 'Enter a valid 10-digit mobile' : null;
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: floorCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Floor / Unit *',
                      hintText: 'e.g. 1st Floor, Ground Annexe, Unit 2A',
                      prefixIcon: Icon(Icons.door_front_door_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Enter floor or unit' : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: familyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Family size',
                            hintText: 'e.g. 3',
                            prefixIcon: Icon(Icons.groups_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: vehicleCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Vehicle no.',
                            hintText: 'KA-01-XX-1234',
                            prefixIcon: Icon(Icons.directions_car_outlined),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: passwordCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Initial Login Password *',
                      hintText: 'Min 6 characters',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 6) ? 'Min 6 characters' : null,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: submitting
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => submitting = true);
                              try {
                                final auth = context.read<AuthProvider>();
                                final nav = Navigator.of(sheetCtx);
                                final messenger = ScaffoldMessenger.of(context);
                                final created = await auth.addTenant(
                                  name: nameCtrl.text,
                                  phone: phoneCtrl.text,
                                  floorUnit: floorCtrl.text,
                                  vehicleNo: vehicleCtrl.text,
                                  familyMembers: familyCtrl.text,
                                  password: passwordCtrl.text,
                                );
                                if (created != null) {
                                  nav.pop();
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '${created.name} added & approved! Login ID: ${created.phone}',
                                      ),
                                    ),
                                  );
                                }
                              } on ApiException catch (e) {
                                if (sheetCtx.mounted) {
                                  ScaffoldMessenger.of(sheetCtx).showSnackBar(
                                    SnackBar(content: Text(e.message)),
                                  );
                                }
                              } finally {
                                if (sheetCtx.mounted) {
                                  setModalState(() => submitting = false);
                                }
                              }
                            },
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                      label: Text(submitting ? 'Adding...' : 'Add & Auto-Approve Tenant'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final resident = auth.resident;
    final tenants = auth.myTenants;
    final pending = tenants.where((t) => t.isPending).toList();
    final active = tenants.where((t) => t.isApproved).toList();
    final past = tenants.where((t) => t.isVacated || t.isRejected).toList();

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        title: const Text('My Tenants'),
      ),
      floatingActionButton: resident?.isOwner == true
          ? FloatingActionButton.extended(
              onPressed: _openAddTenantSheet,
              backgroundColor: AppColors.forest,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Add Tenant'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => auth.loadMyTenants(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          children: [
            // Owner Site Header & Summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.forestHeader, AppColors.forestSoft],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.key_outlined, color: Color(0xFFFFE5B8), size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Site ${resident?.siteNo ?? ''} · Tenant Access',
                        style: AppTypography.displayTitle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Approve rental tenants staying at your BDA site so they get BDA circulars, civic issue reporting, and neighbor buy & sell. Community voting stays 1 vote per site (Owner only).',
                    style: AppTypography.uiText(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.86),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _SummaryPill(label: 'Active', value: '${active.length}'),
                      const SizedBox(width: 8),
                      _SummaryPill(label: 'Pending', value: '${pending.length}'),
                      const SizedBox(width: 8),
                      _SummaryPill(label: 'Past', value: '${past.length}'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (auth.loadingTenants && tenants.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (tenants.isEmpty)
              Container(
                padding: const EdgeInsets.all(26),
                decoration: AppDecorations.softCard(radius: 16),
                child: Column(
                  children: [
                    const Icon(Icons.people_outline_rounded, size: 44, color: AppColors.muted),
                    const SizedBox(height: 10),
                    Text(
                      'No rental tenants linked yet',
                      style: AppTypography.displayTitle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap "Add Tenant" below to grant app access to a family renting a floor at Site ${resident?.siteNo ?? ''}.',
                      textAlign: TextAlign.center,
                      style: AppTypography.uiText(fontSize: 13, color: AppColors.muted, height: 1.4),
                    ),
                  ],
                ),
              )
            else ...[
              if (pending.isNotEmpty) ...[
                _SectionTitle('Pending Your Approval (${pending.length})'),
                const SizedBox(height: 8),
                for (final t in pending)
                  _TenantCard(
                    tenant: t,
                    onCall: () => _callTenant(t.phone),
                    onApprove: () => _updateStatus(t, approvalStatus: 'Approved'),
                    onReject: () => _updateStatus(t, approvalStatus: 'Rejected'),
                  ),
                const SizedBox(height: 12),
              ],
              if (active.isNotEmpty) ...[
                _SectionTitle('Active Tenants (${active.length})'),
                const SizedBox(height: 8),
                for (final t in active)
                  _TenantCard(
                    tenant: t,
                    onCall: () => _callTenant(t.phone),
                    onRenew: () => _updateStatus(t, renew: true),
                    onVacate: () => _updateStatus(t, approvalStatus: 'Vacated'),
                  ),
                const SizedBox(height: 12),
              ],
              if (past.isNotEmpty) ...[
                _SectionTitle('Past / Vacated (${past.length})'),
                const SizedBox(height: 8),
                for (final t in past)
                  _TenantCard(
                    tenant: t,
                    onCall: () => _callTenant(t.phone),
                    onApprove: () => _updateStatus(t, approvalStatus: 'Approved'),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: AppTypography.displayTitle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
            Text(
              label,
              style: AppTypography.uiText(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.82),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTypography.displayTitle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: AppColors.ink,
      ),
    );
  }
}

class _TenantCard extends StatelessWidget {
  final TenantRecord tenant;
  final VoidCallback onCall;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onRenew;
  final VoidCallback? onVacate;

  const _TenantCard({
    required this.tenant,
    required this.onCall,
    this.onApprove,
    this.onReject,
    this.onRenew,
    this.onVacate,
  });

  @override
  Widget build(BuildContext context) {
    final badgeBg = tenant.isApproved
        ? AppColors.paidBg
        : tenant.isPending
            ? AppColors.dueBg
            : AppColors.surfaceBg;
    final badgeFg = tenant.isApproved
        ? AppColors.paidText
        : tenant.isPending
            ? AppColors.dueText
            : AppColors.muted;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: AppDecorations.softCard(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.chipBg,
                child: Text(
                  tenant.name.isNotEmpty ? tenant.name[0].toUpperCase() : 'T',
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
                      tenant.name,
                      style: AppTypography.displayTitle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      '${tenant.floorUnit} · ${tenant.phone}',
                      style: AppTypography.uiText(
                        fontSize: 12.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tenant.approvalStatus,
                  style: AppTypography.uiText(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: badgeFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              if (tenant.validUntil.isNotEmpty)
                _MetaChip(icon: Icons.event_available_outlined, text: 'Valid till ${tenant.validUntil}'),
              if (tenant.vehicleNo.isNotEmpty)
                _MetaChip(icon: Icons.directions_car_outlined, text: tenant.vehicleNo),
              if (tenant.familyMembers.isNotEmpty)
                _MetaChip(icon: Icons.groups_outlined, text: '${tenant.familyMembers} members'),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onCall,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.call_outlined, size: 16),
                label: const Text('Call'),
              ),
              if (onApprove != null)
                FilledButton.icon(
                  onPressed: onApprove,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: Text(tenant.isPending ? 'Approve' : 'Re-Activate'),
                ),
              if (onReject != null)
                TextButton(
                  onPressed: onReject,
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  child: const Text('Decline'),
                ),
              if (onRenew != null)
                OutlinedButton.icon(
                  onPressed: onRenew,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: const Icon(Icons.autorenew_rounded, size: 16),
                  label: const Text('Renew +11m'),
                ),
              if (onVacate != null)
                TextButton.icon(
                  onPressed: onVacate,
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  icon: const Icon(Icons.person_off_outlined, size: 16),
                  label: const Text('Mark Vacated'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MetaChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.forestSoft),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTypography.uiText(fontSize: 12, color: AppColors.muted),
        ),
      ],
    );
  }
}
