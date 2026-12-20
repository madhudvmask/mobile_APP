import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../data/mock_data.dart';
import '../providers/auth_provider.dart';
import '../providers/layout_provider.dart';
import '../providers/notification_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/profile_avatar.dart';
import 'bda_updates_screen.dart';
import 'my_tenants_screen.dart';
import 'splash_screen.dart';

/// Exact My profile screen matching approved PDF 13-profile,
/// with live profile photo upload & profile details edit dialog.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _uploading = false;

  Future<void> _pickAndUploadPhoto() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      setState(() => _uploading = true);
      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      final auth = context.read<AuthProvider>();
      final layout = context.read<LayoutProvider>();
      final uploadedUrl = await auth.uploadPhotoBytes(
        bytes: bytes,
        filename: picked.name,
        prefix: 'resident-${auth.resident?.siteNo ?? 'user'}',
      );
      if (!mounted) return;

      if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
        await auth.updateProfile(photoUrl: uploadedUrl);
        await layout.refresh(token: auth.token);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo updated')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Start the Node server (npm start) to save uploaded photos.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick photo: $e')),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _openEditDialog() {
    final auth = context.read<AuthProvider>();
    final res = auth.resident;
    final isTenant = res?.isTenant ?? false;
    final nameController = TextEditingController(text: res?.name ?? '');
    final phoneController = TextEditingController(text: res?.phone ?? '');
    final altPhoneController = TextEditingController(text: res?.alternatePhone ?? '');
    final emailController = TextEditingController(text: res?.email ?? '');
    final floorController = TextEditingController(text: res?.floorUnit ?? '');
    final dimensionController = TextEditingController(text: res?.plotDimension ?? '');
    final addressController = TextEditingController(text: res?.currentAddress ?? '');
    final familyController = TextEditingController(text: res?.familyMembers ?? '');
    final vehicleController = TextEditingController(text: res?.vehicleNo ?? '');
    const statusChoices = [
      'House Built · Owner',
      'Owner Occupied',
      'Vacant Plot',
      'Under Construction',
      'Rented Out',
    ];
    String plotStatus = statusChoices.contains(res?.plotStatus)
        ? res!.plotStatus
        : 'House Built · Owner';

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Edit profile details'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Full name'),
                ),
                const SizedBox(height: 12),
                if (isTenant) ...[
                  TextField(
                    controller: floorController,
                    decoration: const InputDecoration(labelText: 'Floor / Unit'),
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone number'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: altPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Alternate / WhatsApp number'),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email address'),
                ),
                if (!isTenant) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: plotStatus,
                    decoration: const InputDecoration(labelText: 'Plot status'),
                    items: statusChoices
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => plotStatus = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: dimensionController,
                    decoration: const InputDecoration(labelText: 'Plot dimension (e.g. 30x40)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: addressController,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Current residential address'),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: familyController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Family members'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: vehicleController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Vehicle number(s)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final navigator = Navigator.of(dialogContext);
                final messenger = ScaffoldMessenger.of(context);
                final layout = context.read<LayoutProvider>();
                await auth.updateProfile(
                  name: nameController.text.trim(),
                  phone: isTenant ? null : phoneController.text.trim(),
                  alternatePhone: isTenant ? null : altPhoneController.text.trim(),
                  email: emailController.text.trim(),
                  floorUnit: isTenant ? floorController.text.trim() : null,
                  plotStatus: isTenant ? null : plotStatus,
                  plotDimension: isTenant ? null : dimensionController.text.trim(),
                  currentAddress: isTenant ? null : addressController.text.trim(),
                  familyMembers: familyController.text.trim(),
                  vehicleNo: vehicleController.text.trim().toUpperCase(),
                );
                await layout.refresh(token: auth.token);
                navigator.pop();
                messenger.showSnackBar(
                  const SnackBar(content: Text('Profile updated')),
                );
              },
              style: FilledButton.styleFrom(minimumSize: const Size(90, 42)),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _openDeleteAccountDialog() {
    final passwordCtrl = TextEditingController();
    bool deleting = false;
    String? errorMsg;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: const Text('Delete Account'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This permanently deletes your login, profile details, push tokens, and active listings. This action cannot be undone.',
                style: AppTypography.uiText(
                  fontSize: 13,
                  color: AppColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passwordCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm your password *',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: 8),
                Text(
                  errorMsg!,
                  style: AppTypography.uiText(
                    fontSize: 12.5,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: deleting ? null : () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: deleting
                  ? null
                  : () async {
                      final pwd = passwordCtrl.text;
                      if (pwd.isEmpty) {
                        setDialogState(() => errorMsg = 'Enter your password to confirm.');
                        return;
                      }
                      setDialogState(() {
                        deleting = true;
                        errorMsg = null;
                      });
                      try {
                        final auth = context.read<AuthProvider>();
                        final notifs = context.read<NotificationProvider>();
                        final token = auth.token;
                        await notifs.clearOnLogout(token: token);
                        await auth.deleteAccount(password: pwd);
                        if (!mounted) return;
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const SplashScreen()),
                          (_) => false,
                        );
                      } on ApiException catch (e) {
                        setDialogState(() {
                          deleting = false;
                          errorMsg = e.message;
                        });
                      } catch (e) {
                        setDialogState(() {
                          deleting = false;
                          errorMsg = 'Could not delete account: $e';
                        });
                      }
                    },
              child: Text(deleting ? 'Deleting...' : 'Delete Permanently'),
            ),
          ],
        ),
      ),
    ).then((_) => passwordCtrl.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final resident = context.watch<AuthProvider>().resident;
    final name = resident?.name ?? 'Ramesh Kumar';
    final siteNo = resident?.siteNo ?? '7B-218';
    final phone = resident?.phone ?? '+91 98451 12201';
    final photoUrl = resident?.photoUrl ?? '';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.forest,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.forest),
        title: Text(
          'My profile',
          style: AppTypography.uiText(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.forest,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            children: [
              // Large circular avatar with tap-to-upload camera badge
              GestureDetector(
                onTap: _uploading ? null : _pickAndUploadPhoto,
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    ProfileAvatar(
                      photoUrl: photoUrl,
                      name: name,
                      size: 98,
                      usePersonIconFallback: true,
                    ),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.forest,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: _uploading
                          ? const Padding(
                              padding: EdgeInsets.all(6),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.photo_camera_outlined,
                              size: 16,
                              color: Colors.white,
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                name,
                style: AppTypography.uiText(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: (resident?.isTenant ?? false) ? AppColors.dueBg : AppColors.paidBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  resident?.roleBadgeLabel ?? 'Verified Plot Owner',
                  style: AppTypography.uiText(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: (resident?.isTenant ?? false) ? AppColors.dueText : AppColors.paidText,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.apartment_outlined,
                    size: 17,
                    color: AppColors.forest,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    (resident?.isTenant ?? false)
                        ? 'Site $siteNo${(resident?.ownerName.isNotEmpty ?? false) ? ' · Owner: ${resident!.ownerName}' : ''}'
                        : 'Site $siteNo · ${resident?.plotStatus ?? 'House Built · Owner'}',
                    style: AppTypography.uiText(
                      fontSize: 14.5,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.phone_outlined,
                    size: 16,
                    color: AppColors.forest,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    phone,
                    style: AppTypography.uiText(
                      fontSize: 14.5,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Owner's Rental Tenants Shortcut OR Tenant Lease Validity Card
              if (resident?.isOwner ?? true) ...[
                Container(
                  decoration: AppDecorations.softCard(radius: 16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const MyTenantsScreen()),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: AppColors.chipBg,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.key_outlined,
                              color: AppColors.forest,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Rental Tenants (Site $siteNo)',
                                  style: AppTypography.uiText(
                                    fontSize: 12.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Approve, add or revoke tenants',
                                  style: AppTypography.uiText(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.forest,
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
                const SizedBox(height: 12),
              ] else if ((resident?.validUntil ?? '').isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppDecorations.softCard(radius: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.event_available_outlined, size: 24, color: AppColors.forest),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rental Access Validity',
                              style: AppTypography.uiText(fontSize: 12.5, color: AppColors.muted),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Valid till ${resident!.validUntil}${resident.approvedBy.isNotEmpty ? ' · Approved by ${resident.approvedBy}' : ''}',
                              style: AppTypography.uiText(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.forest,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // BDA Plot Status card
              Container(
                decoration: AppDecorations.softCard(radius: 16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const BdaUpdatesScreen(showBack: true),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.chipBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.account_balance_outlined,
                            color: AppColors.forest,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'BDA Layout Status',
                                style: AppTypography.uiText(
                                  fontSize: 12.5,
                                  color: AppColors.muted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                resident?.plotStatus.isNotEmpty == true
                                    ? resident!.plotStatus
                                    : 'Verified BDA Site Owner',
                                style: AppTypography.uiText(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.forest,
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
              const SizedBox(height: 12),

              // Address card matching PDF 13
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppDecorations.softCard(radius: 16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 24,
                      color: AppColors.forest,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Address',
                            style: AppTypography.uiText(
                              fontSize: 12.5,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            (resident?.currentAddress.isNotEmpty ?? false)
                                ? resident!.currentAddress
                                : LayoutMeta.locationShort,
                            style: AppTypography.uiText(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if ((resident?.email.isNotEmpty ?? false) ||
                  (resident?.alternatePhone.isNotEmpty ?? false) ||
                  (resident?.plotDimension.isNotEmpty ?? false) ||
                  (resident?.familyMembers.isNotEmpty ?? false) ||
                  (resident?.vehicleNo.isNotEmpty ?? false)) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: AppDecorations.softCard(radius: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Resident details',
                        style: AppTypography.uiText(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (resident!.email.isNotEmpty)
                        _ProfileInfoRow(icon: Icons.email_outlined, label: 'Email', value: resident.email),
                      if (resident.alternatePhone.isNotEmpty)
                        _ProfileInfoRow(icon: Icons.phone_android_outlined, label: 'Alt phone', value: resident.alternatePhone),
                      if (resident.plotDimension.isNotEmpty)
                        _ProfileInfoRow(icon: Icons.square_foot_outlined, label: 'Plot dimension', value: resident.plotDimension),
                      if (resident.familyMembers.isNotEmpty)
                        _ProfileInfoRow(icon: Icons.groups_outlined, label: 'Family members', value: resident.familyMembers),
                      if (resident.vehicleNo.isNotEmpty)
                        _ProfileInfoRow(icon: Icons.directions_car_outlined, label: 'Vehicle no.', value: resident.vehicleNo),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),

              OutlinedButton.icon(
                onPressed: _openEditDialog,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit details'),
              ),
              const SizedBox(height: 14),

              TextButton(
                onPressed: () {
                  final auth = context.read<AuthProvider>();
                  final token = auth.token;
                  context.read<NotificationProvider>().clearOnLogout(token: token);
                  auth.signOut();
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const SplashScreen()),
                    (_) => false,
                  );
                },
                child: Text(
                  'Logout',
                  style: AppTypography.uiText(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: _openDeleteAccountDialog,
                icon: const Icon(Icons.delete_forever_outlined, size: 18, color: AppColors.danger),
                label: Text(
                  'Delete Account',
                  style: AppTypography.uiText(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Bottom brand footer
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const ArkavathiCivicGlyph(
                    size: 28,
                    color: AppColors.forestSoft,
                    filled: true,
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ARKAVATHI',
                        style: AppTypography.displayTitle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.forest,
                          letterSpacing: 1.0,
                        ),
                      ),
                      Text(
                        'CONNECT · BDA',
                        style: AppTypography.uiText(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: AppColors.forestSoft,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.forest),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: AppTypography.uiText(
              fontSize: 13,
              color: AppColors.muted,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.uiText(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
