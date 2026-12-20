import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import 'login_screen.dart';
import 'terms_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _siteController = TextEditingController();
  final _floorUnitController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _altPhoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _familyMembersController = TextEditingController();
  final _vehicleNoController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  String _accountType = 'owner'; // 'owner' | 'tenant'
  bool get _isTenant => _accountType == 'tenant';

  String _plotStatus = 'House Built · Owner';
  String _plotDimension = '30x40';
  String? _photoDataUrl;
  String? _photoName;

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedTerms = false;
  bool _submitting = false;

  Future<void> _openTermsAndAccept() async {
    final accepted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const TermsScreen(requireAccept: true),
      ),
    );
    if (accepted == true && mounted) {
      setState(() => _acceptedTerms = true);
    }
  }

  static const List<String> _plotStatusOptions = [
    'House Built · Owner',
    'Vacant Plot',
    'Under Construction',
    'Rented Out',
  ];

  static const List<String> _plotDimensionOptions = [
    '30x40',
    '30x50',
    '40x60',
    '50x80',
    'Odd / Corner',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _siteController.dispose();
    _floorUnitController.dispose();
    _ownerNameController.dispose();
    _phoneController.dispose();
    _altPhoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _familyMembersController.dispose();
    _vehicleNoController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickProfilePhoto() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1000,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      final ext = picked.name.split('.').last.toLowerCase();
      final mime = switch (ext) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'gif' => 'image/gif',
        _ => 'image/jpeg',
      };
      final dataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
      if (!mounted) return;
      setState(() {
        _photoDataUrl = dataUrl;
        _photoName = picked.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select image: $e')),
      );
    }
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    setState(() => _submitting = true);
    try {
      final auth = context.read<AuthProvider>();
      final siteNo = _siteController.text.trim().toUpperCase();

      final message = await auth.register(
        accountType: _accountType,
        name: _nameController.text,
        siteNo: siteNo,
        floorUnit: _floorUnitController.text,
        ownerName: _ownerNameController.text,
        phone: _phoneController.text,
        alternatePhone: _altPhoneController.text,
        email: _emailController.text,
        plotStatus: _plotStatus,
        plotDimension: _plotDimension,
        currentAddress: _addressController.text,
        familyMembers: _familyMembersController.text,
        vehicleNo: _vehicleNoController.text,
        password: _passwordController.text,
        photoDataUrl: _photoDataUrl,
      );
      if (!mounted) return;
      setState(() => _submitting = false);

      final loginHint = _isTenant
          ? _phoneController.text.replaceAll(RegExp(r'\D'), '')
          : siteNo;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.dueBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.hourglass_top_rounded,
              color: AppColors.dueText,
              size: 30,
            ),
          ),
          title: Text(
            _isTenant ? 'Owner / Admin Approval Required' : 'Admin Approval Required',
            textAlign: TextAlign.center,
            style: AppTypography.uiText(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTypography.uiText(
                  fontSize: 13.5,
                  height: 1.45,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dueBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.dueText.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.dueText,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _isTenant
                            ? 'Tenant request for Site $siteNo is pending Owner or Admin verification. Once approved, sign in with mobile $loginHint.'
                            : 'Site $siteNo is pending verification. Once the Admin approves, you can sign in.',
                        style: AppTypography.uiText(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.dueText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => LoginScreen(
                      initialSiteNo: loginHint,
                      initialWarningMessage: _isTenant
                          ? 'Tenant request submitted for Site $siteNo. Once the Plot Owner or Admin approves, sign in using your mobile number.'
                          : 'Registration submitted for Site $siteNo. To log in, an Association Admin needs to approve your account first.',
                    ),
                  ),
                  (_) => false,
                );
              },
              child: const Text('Back to Sign in'),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Scenic sky-mist header with Arkavathi 7th Block lockup
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFFFFF), Color(0xFFECF3ED)],
                ),
              ),
              child: Stack(
                children: [
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Opacity(
                      opacity: 0.45,
                      child: JakkurHorizonBackdrop(height: 80),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 16, 22),
                      child: Column(
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                color: AppColors.forest,
                              ),
                            ),
                          ),
                          const ArkavathiBrandLockup(
                            filledGlyph: true,
                            titleSize: 24,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Create account',
                      style: AppTypography.displayTitle(
                        fontSize: 25,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Select whether you are a BDA Plot Owner or a Rental Tenant staying in Arkavathi Layout.',
                      style: AppTypography.uiText(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Role Selector: Plot Owner vs Rental Tenant
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment<String>(
                          value: 'owner',
                          icon: Icon(Icons.home_outlined, size: 17),
                          label: Text('Plot Owner'),
                        ),
                        ButtonSegment<String>(
                          value: 'tenant',
                          icon: Icon(Icons.key_outlined, size: 17),
                          label: Text('Rental Tenant'),
                        ),
                      ],
                      selected: {_accountType},
                      onSelectionChanged: (sel) {
                        setState(() => _accountType = sel.first);
                      },
                    ),
                    const SizedBox(height: 14),

                    // Approval Warning Banner
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.dueBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.dueText.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.dueText,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _isTenant
                                  ? 'Tenant access requires approval by your Plot Owner or Association Admin. You will sign in using your 10-digit mobile number.'
                                  : 'Admin approval is required after registration. You will be able to log in once the Committee approves your BDA site.',
                              style: AppTypography.uiText(
                                fontSize: 12,
                                height: 1.35,
                                fontWeight: FontWeight.w500,
                                color: AppColors.dueText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Section 1: Personal & Contact Details
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppDecorations.softCard(radius: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionHeader('1. Personal & Contact Details'),
                          const SizedBox(height: 12),
                          const _FieldLabel('Full name *'),
                          TextFormField(
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              hintText: _isTenant
                                  ? 'Enter tenant full name'
                                  : 'Enter plot owner full name',
                              prefixIcon: const Icon(Icons.person_outline),
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Enter your full name'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          _FieldLabel(_isTenant
                              ? 'Mobile number (Your Login ID) *'
                              : 'Mobile number *'),
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              hintText: 'Enter 10 digit mobile number',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                            validator: (v) => v == null ||
                                    v.replaceAll(RegExp(r'\D'), '').length < 10
                                ? 'Enter a valid 10-digit mobile number'
                                : null,
                          ),
                          if (!_isTenant) ...[
                            const SizedBox(height: 14),
                            const _FieldLabel('Alternate / WhatsApp number'),
                            TextFormField(
                              controller: _altPhoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                hintText: 'Optional secondary or WhatsApp number',
                                prefixIcon: Icon(Icons.phone_android_outlined),
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          _FieldLabel(_isTenant ? 'Email address' : 'Email address *'),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              hintText: 'Enter your email address',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: (v) {
                              final text = (v ?? '').trim();
                              if (_isTenant && text.isEmpty) return null;
                              if (text.isEmpty || !text.contains('@')) {
                                return 'Enter a valid email address';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Section 2: Site & Residence Information
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppDecorations.softCard(radius: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SectionHeader(_isTenant
                              ? '2. Rental House & Site Details'
                              : '2. Site & Residence Details'),
                          const SizedBox(height: 12),
                          _FieldLabel(_isTenant
                              ? 'BDA Site / House number where you stay *'
                              : 'Site / Plot number *'),
                          TextFormField(
                            controller: _siteController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              hintText: 'e.g. 7B-218, 7B-402',
                              prefixIcon: Icon(Icons.location_on_outlined),
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Enter your site or plot number'
                                : null,
                          ),
                          if (_isTenant) ...[
                            const SizedBox(height: 14),
                            const _FieldLabel('Floor / Unit *'),
                            TextFormField(
                              controller: _floorUnitController,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                hintText: 'e.g. 1st Floor, Ground Annexe, Unit 2B',
                                prefixIcon: Icon(Icons.door_front_door_outlined),
                              ),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Enter floor or portion details'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            const _FieldLabel('Landlord / Plot Owner Name (Optional)'),
                            TextFormField(
                              controller: _ownerNameController,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                hintText: 'Helps verify your site quickly',
                                prefixIcon: Icon(Icons.person_pin_outlined),
                              ),
                            ),
                          ] else ...[
                            const SizedBox(height: 14),
                            const _FieldLabel('Plot status *'),
                            DropdownButtonFormField<String>(
                              initialValue: _plotStatus,
                              decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.home_work_outlined),
                              ),
                              items: _plotStatusOptions
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _plotStatus = v);
                              },
                            ),
                            const SizedBox(height: 14),
                            const _FieldLabel('Plot dimension *'),
                            DropdownButtonFormField<String>(
                              initialValue: _plotDimension,
                              decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.square_foot_outlined),
                              ),
                              items: _plotDimensionOptions
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _plotDimension = v);
                              },
                            ),
                            const SizedBox(height: 14),
                            const _FieldLabel('Current residential address *'),
                            TextFormField(
                              controller: _addressController,
                              maxLines: 2,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: const InputDecoration(
                                hintText: 'House / Flat no., Street, Area, City',
                                prefixIcon: Icon(Icons.home_outlined),
                              ),
                              validator: (v) => v == null || v.trim().length < 5
                                  ? 'Enter your current residential address'
                                  : null,
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const _FieldLabel('Family members'),
                                    TextFormField(
                                      controller: _familyMembersController,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        hintText: 'e.g. 4',
                                        prefixIcon: Icon(Icons.groups_outlined),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const _FieldLabel('Vehicle no.'),
                                    TextFormField(
                                      controller: _vehicleNoController,
                                      textCapitalization:
                                          TextCapitalization.characters,
                                      decoration: const InputDecoration(
                                        hintText: 'KA-01-AB-1234',
                                        prefixIcon: Icon(
                                          Icons.directions_car_outlined,
                                        ),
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
                    const SizedBox(height: 16),

                    // Section 3: Profile Photo (Optional) — no sensitive documents collected
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppDecorations.softCard(radius: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionHeader('3. Profile Photo (Optional)'),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _pickProfilePhoto,
                            icon: Icon(
                              _photoDataUrl != null
                                  ? Icons.check_circle_outline
                                  : Icons.add_a_photo_outlined,
                            ),
                            label: Text(
                              _photoName != null
                                  ? 'Photo attached: $_photoName'
                                  : (_isTenant
                                      ? 'Upload tenant profile photo'
                                      : 'Upload owner profile photo'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No Sale Deed, Khata, Aadhaar, or Rental Agreement upload is required. Verification is done directly by the Committee / Plot Owner.',
                            style: AppTypography.uiText(
                              fontSize: 11.5,
                              height: 1.35,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Section 4: Account Password
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppDecorations.softCard(radius: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionHeader('4. Account Password'),
                          const SizedBox(height: 12),
                          const _FieldLabel('Password *'),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              hintText: 'Create your password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () {
                                  setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  );
                                },
                              ),
                            ),
                            validator: (v) => v == null || v.length < 6
                                ? 'Minimum 6 characters required'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          const _FieldLabel('Confirm password *'),
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirm,
                            decoration: InputDecoration(
                              hintText: 'Re-enter your password',
                              prefixIcon: const Icon(Icons.lock_reset_outlined),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirm
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () {
                                  setState(
                                    () => _obscureConfirm = !_obscureConfirm,
                                  );
                                },
                              ),
                            ),
                            validator: (v) => v != _passwordController.text
                                ? 'Passwords do not match'
                                : null,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Minimum 6 characters with letters and numbers',
                            style: AppTypography.uiText(
                              fontSize: 11.5,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Terms & Conditions Gate (must open & read before registering)
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _openTermsAndAccept,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _acceptedTerms ? AppColors.paidBg : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _acceptedTerms
                                ? AppColors.forest.withValues(alpha: 0.4)
                                : AppColors.border,
                            width: _acceptedTerms ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _acceptedTerms
                                  ? Icons.check_circle_rounded
                                  : Icons.description_outlined,
                              color: _acceptedTerms
                                  ? AppColors.forest
                                  : AppColors.dueText,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _acceptedTerms
                                        ? 'Terms & Conditions accepted'
                                        : 'Read Terms & Conditions *',
                                    style: AppTypography.uiText(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: _acceptedTerms
                                          ? AppColors.forest
                                          : AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _acceptedTerms
                                        ? 'Tap to view Terms & Privacy again'
                                        : 'You must read & accept before registering',
                                    style: AppTypography.uiText(
                                      fontSize: 12,
                                      color: _acceptedTerms
                                          ? AppColors.forestSoft
                                          : AppColors.muted,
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
                    const SizedBox(height: 16),

                    FilledButton(
                      onPressed: (_submitting || !_acceptedTerms)
                          ? null
                          : _handleRegister,
                      child: _submitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(_isTenant
                              ? 'Submit for Owner / Admin Approval'
                              : 'Submit for Admin Approval'),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        const Expanded(child: Divider(color: AppColors.border)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'or',
                            style: AppTypography.uiText(
                              fontSize: 12.5,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        const Expanded(child: Divider(color: AppColors.border)),
                      ],
                    ),
                    const SizedBox(height: 8),

                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text.rich(
                          TextSpan(
                            text: 'Already have an account? ',
                            style: AppTypography.uiText(
                              fontSize: 14,
                              color: AppColors.muted,
                            ),
                            children: [
                              TextSpan(
                                text: 'Sign in',
                                style: AppTypography.uiText(
                                  fontSize: 14,
                                  color: AppColors.forest,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTypography.uiText(
        fontSize: 14.5,
        fontWeight: FontWeight.w800,
        color: AppColors.forest,
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: AppTypography.uiText(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
