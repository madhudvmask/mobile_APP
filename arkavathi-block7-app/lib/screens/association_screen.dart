import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/mock_data.dart';
import '../providers/layout_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/call_chip_button.dart';
import '../widgets/profile_avatar.dart';

/// Exact Association screen matching approved PDF 09-association.
class AssociationScreen extends StatelessWidget {
  const AssociationScreen({super.key});

  Future<void> _sendEmail(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: LayoutMeta.email,
      queryParameters: {'subject': 'Arkavathi Connect Resident Query'},
    );
    try {
      final launched = await launchUrl(uri);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Email: ${LayoutMeta.email}')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Email: ${LayoutMeta.email}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceBg,
        foregroundColor: AppColors.forest,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.forest),
        title: Text(
          'Association',
          style: AppTypography.uiText(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.forest,
          ),
        ),
      ),
      body: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Opacity(
              opacity: 0.45,
              child: JakkurHorizonBackdrop(height: 95),
            ),
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
            children: [
              // Arkavathi Block 7 Civic Crest
              const Center(
                child: ArkavathiEmblem(
                  size: 98,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'Arkavathi Layout\nResidents Association (BDA)',
                textAlign: TextAlign.center,
                style: AppTypography.uiText(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.forest,
                  height: 1.22,
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 30,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.forest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'We are committed to fostering community well-being, maintaining our surroundings, and building a harmonious neighborhood for all residents.',
                textAlign: TextAlign.center,
                style: AppTypography.uiText(
                  fontSize: 13.5,
                  height: 1.5,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 18),

              // Address & Email card matching PDF 09-association
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppDecorations.softCard(radius: 16),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: AppColors.chipBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.location_on_rounded,
                            size: 18,
                            color: AppColors.forest,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'Arkavathi Layout (BDA),\nJakkur & Yelahanka Zone,\nBengaluru 560064',
                            style: AppTypography.uiText(
                              fontSize: 14,
                              height: 1.4,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24, color: AppColors.border),
                    InkWell(
                      onTap: () => _sendEmail(context),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: AppColors.chipBg,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.email_rounded,
                              size: 18,
                              color: AppColors.forest,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            LayoutMeta.email,
                            style: AppTypography.uiText(
                              fontSize: 14,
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
              const SizedBox(height: 22),

              Text(
                'Association Committee',
                style: AppTypography.uiText(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 12),

              ...context.watch<LayoutProvider>().members.map(
                (member) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: AppDecorations.softCard(radius: 16),
                    child: Row(
                      children: [
                        ProfileAvatar(
                          photoUrl: member.photoUrl,
                          name: member.name,
                          size: 48,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member.role,
                                style: AppTypography.uiText(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.forestSoft,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                member.name,
                                style: AppTypography.uiText(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                        CallChipButton(phone: member.phone),
                      ],
                    ),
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
