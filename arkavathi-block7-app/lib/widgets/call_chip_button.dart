import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

class CallChipButton extends StatelessWidget {
  final String phone;
  final String label;
  final bool outlined;

  const CallChipButton({
    super.key,
    required this.phone,
    this.label = 'Call',
    this.outlined = true,
  });

  Future<void> _makeCall(BuildContext context) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri(scheme: 'tel', path: cleaned);
    try {
      final launched = await launchUrl(uri);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Dial $phone')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Dial $phone')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: outlined ? Colors.white : AppColors.chipBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: outlined ? AppColors.forest.withValues(alpha: 0.45) : Colors.transparent,
        ),
      ),
      child: InkWell(
        onTap: () => _makeCall(context),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.phone_rounded, size: 15, color: AppColors.forest),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTypography.uiText(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
