import 'package:material_ui/material_ui.dart';
import '../data/mock_data.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// Approved Landing Screen (matches 01-splash in PDF).
/// Stays on the landing screen until the user explicitly taps Login or Register.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _openLogin() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _openRegister() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F9FE),
      body: Stack(
        children: [
          // Soft airy sky-mist radial backdrop
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.22),
                radius: 1.15,
                colors: [Color(0xFFFFFFFF), Color(0xFFEEF4FC)],
              ),
            ),
          ),

          // Delicate top-right botanical leaf sprig (matching PDF 01-splash)
          Positioned(
            top: -12,
            right: -22,
            child: Transform.rotate(
              angle: -0.45,
              child: const Opacity(
                opacity: 0.16,
                child: ArkavathiCivicGlyph(
                  size: 170,
                  color: AppColors.forestSoft,
                  filled: true,
                ),
              ),
            ),
          ),

          // Layered sage hills, trees, and misty skyline along the bottom
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: JakkurHorizonBackdrop(height: 195),
          ),

          // Centered landing hero + Arkavathi Connect crest + Login CTA
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    const Spacer(flex: 2),

                    // Prominent Arkavathi Connect Crest Logo
                    Container(
                      width: 152,
                      height: 152,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.85),
                        border: Border.all(
                          color: AppColors.sageLight,
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14173054),
                            blurRadius: 24,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const ArkavathiEmblem(
                        size: 124,
                        color: AppColors.forest,
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Editorial serif title
                    Text(
                      LayoutMeta.shortName,
                      textAlign: TextAlign.center,
                      style: AppTypography.serifTitle(
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        color: AppColors.forest,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'BDA Layout Residents & Owners',
                      textAlign: TextAlign.center,
                      style: AppTypography.uiText(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w400,
                        color: AppColors.forestSoft,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Botanical hairline divider
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 74,
                          height: 1,
                          color: AppColors.sageLight,
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: ArkavathiCivicGlyph(
                            size: 20,
                            color: AppColors.forestSoft,
                            filled: true,
                          ),
                        ),
                        Container(
                          width: 74,
                          height: 1,
                          color: AppColors.sageLight,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Text(
                      LayoutMeta.tagline,
                      textAlign: TextAlign.center,
                      style: AppTypography.uiText(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 18),

                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 18,
                          color: AppColors.forest,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          LayoutMeta.locationShort,
                          style: AppTypography.uiText(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),

                    const Spacer(flex: 2),

                    // Explicit Login action — Login screen only opens on tap
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _openLogin,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.forest,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Login'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _openRegister,
                      child: Text.rich(
                        TextSpan(
                          text: 'New resident? ',
                          style: AppTypography.uiText(
                            fontSize: 13.5,
                            color: AppColors.ink,
                            fontWeight: FontWeight.w500,
                          ),
                          children: [
                            TextSpan(
                              text: 'Register',
                              style: AppTypography.uiText(
                                fontSize: 13.5,
                                color: AppColors.forest,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
