import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/complaint_provider.dart';
import '../providers/layout_provider.dart';
import '../providers/notification_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import 'main_shell.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final String? initialSiteNo;
  final String? initialWarningMessage;

  const LoginScreen({
    super.key,
    this.initialSiteNo,
    this.initialWarningMessage,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _siteController;
  final _passwordController = TextEditingController(
    text: kReleaseMode ? '' : '123456',
  );
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _approvalWarning;
  bool _isRejectedWarning = false;

  @override
  void initState() {
    super.initState();
    _siteController = TextEditingController(
      text: widget.initialSiteNo ?? (kReleaseMode ? '' : '7B-218'),
    );
    if (widget.initialSiteNo != null) {
      _passwordController.clear();
    }
    _approvalWarning = widget.initialWarningMessage;
  }

  @override
  void dispose() {
    _siteController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    setState(() {
      _submitting = true;
      _approvalWarning = null;
      _isRejectedWarning = false;
    });
    try {
      final auth = context.read<AuthProvider>();
      final layout = context.read<LayoutProvider>();
      final complaints = context.read<ComplaintProvider>();
      final notifications = context.read<NotificationProvider>();

      await auth.signIn(
        siteNo: _siteController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      layout.refresh(token: auth.token);
      complaints.loadMyComplaints(token: auth.token);
      notifications.onSignedIn(token: auth.token);

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell()),
        (_) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'PENDING_APPROVAL' ||
          e.code == 'REJECTED_APPROVAL' ||
          e.code == 'TENANT_VACATED' ||
          e.statusCode == 403) {
        setState(() {
          _approvalWarning = e.message;
          _isRejectedWarning =
              e.code == 'REJECTED_APPROVAL' || e.code == 'TENANT_VACATED';
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (Navigator.of(context).canPop())
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.forest,
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 8),
                const Center(
                  child: ArkavathiBrandLockup(
                    subtitle: 'BDA Planned Layout · North Bengaluru',
                    titleSize: 26,
                  ),
                ),
                const SizedBox(height: 30),
                Text(
                  'Welcome back',
                  textAlign: TextAlign.center,
                  style: AppTypography.displayTitle(
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Sign in to your account to continue',
                  textAlign: TextAlign.center,
                  style: AppTypography.uiText(
                    fontSize: 14,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 28),
                if (_approvalWarning != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _isRejectedWarning
                          ? const Color(0xFFFDECEC)
                          : AppColors.dueBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: (_isRejectedWarning
                                ? const Color(0xFFC62828)
                                : AppColors.dueText)
                            .withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _isRejectedWarning
                              ? Icons.error_outline_rounded
                              : Icons.warning_amber_rounded,
                          color: _isRejectedWarning
                              ? const Color(0xFFC62828)
                              : AppColors.dueText,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isRejectedWarning
                                    ? 'Registration Not Approved'
                                    : 'Admin Approval Required',
                                style: AppTypography.uiText(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: _isRejectedWarning
                                      ? const Color(0xFFC62828)
                                      : AppColors.dueText,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _approvalWarning!,
                                style: AppTypography.uiText(
                                  fontSize: 12.5,
                                  height: 1.35,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                Text(
                  'Site No (Owner) or Mobile No (Tenant)',
                  style: AppTypography.uiText(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _siteController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'e.g. 7B-218 (Owner) or 9880112233 (Tenant)',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter your site number or tenant mobile';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                Text(
                  'Password',
                  style: AppTypography.uiText(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    hintText: 'Enter your password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.length < 4) {
                      return 'Password must be at least 4 characters';
                    }
                    return null;
                  },
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Contact the association secretary to reset your password.',
                          ),
                        ),
                      );
                    },
                    child: Text(
                      'Forgot password?',
                      style: AppTypography.uiText(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _handleSignIn,
                  child: const Text('Sign in'),
                ),
                const SizedBox(height: 22),

                // Divider OR
                Row(
                  children: [
                    const Expanded(child: Divider(color: AppColors.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        'OR',
                        style: AppTypography.uiText(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    const Expanded(child: Divider(color: AppColors.border)),
                  ],
                ),
                const SizedBox(height: 20),

                // Community highlight block from mockup
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.chipBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.location_city_outlined,
                          color: AppColors.forest,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your community at your fingertips',
                              style: AppTypography.uiText(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Stay updated, pay dues, raise complaints and connect with neighbors.',
                              style: AppTypography.uiText(
                                fontSize: 12,
                                height: 1.35,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                Center(
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RegisterScreen(),
                        ),
                      );
                    },
                    child: Text.rich(
                      TextSpan(
                        text: 'New here? ',
                        style: AppTypography.uiText(
                          fontSize: 14,
                          color: AppColors.ink,
                        ),
                        children: [
                          TextSpan(
                            text: 'Register',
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
                if (!kReleaseMode)
                  Center(
                    child: Text(
                      'Demo — Owner: 7B-218 | Tenant: 9880112233 (pw: 123456)',
                      textAlign: TextAlign.center,
                      style: AppTypography.uiText(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
