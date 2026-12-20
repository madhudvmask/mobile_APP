import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

/// Displays an uploaded profile photo from the backend when available,
/// falling back cleanly to a local asset or crisp forest-green avatar.
class ProfileAvatar extends StatelessWidget {
  final String photoUrl;
  final String name;
  final double size;
  final bool usePersonIconFallback;

  const ProfileAvatar({
    super.key,
    required this.photoUrl,
    required this.name,
    this.size = 56,
    this.usePersonIconFallback = false,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = ApiService.resolveImageUrl(photoUrl);

    if (resolved.isNotEmpty && !ApiService.disableNetwork) {
      return ClipOval(
        child: Image.network(
          resolved,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallback(),
        ),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    if (usePersonIconFallback) {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: AppColors.chipBg,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.person_rounded,
          size: size * 0.62,
          color: AppColors.forest,
        ),
      );
    }

    return ClipOval(
      child: Image.asset(
        'assets/images/owner-default.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => CircleAvatar(
          radius: size / 2,
          backgroundColor: AppColors.chipBg,
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : 'R',
            style: AppTypography.uiText(
              fontSize: size * 0.36,
              fontWeight: FontWeight.w700,
              color: AppColors.forest,
            ),
          ),
        ),
      ),
    );
  }
}
