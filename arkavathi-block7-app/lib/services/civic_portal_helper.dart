import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/complaint.dart';
import '../theme/app_theme.dart';

class CivicPortal {
  final String id;
  final String name;
  final String shortLabel;
  final String subtitle;
  final String url;
  final IconData icon;

  const CivicPortal({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.subtitle,
    required this.url,
    required this.icon,
  });
}

/// Helper to redirect residents to the official BDA website (and related
/// Bengaluru civic portals) with their complaint text copied for quick paste.
class CivicPortalHelper {
  static const CivicPortal bdaPortal = CivicPortal(
    id: 'bda',
    name: 'Official BDA Website',
    shortLabel: 'BDA Website',
    subtitle: 'BDA roads, drains, CA sites & Arkavathi Layout issues',
    url: 'https://bdabangalore.org/',
    icon: Icons.account_balance_outlined,
  );

  static const CivicPortal janaspandanaPortal = CivicPortal(
    id: 'janaspandana',
    name: 'Janaspandana (Karnataka Govt)',
    shortLabel: 'Janaspandana',
    subtitle: 'Unified Karnataka citizen grievance & BDA/civic escalation',
    url: 'https://ipgrs.karnataka.gov.in/',
    icon: Icons.campaign_outlined,
  );

  static const CivicPortal bbmpPortal = CivicPortal(
    id: 'bbmp',
    name: 'BBMP Portal (Ward 5 · Jakkur)',
    shortLabel: 'BBMP Ward 5',
    subtitle: 'Streetlights, garbage collection & ward civic maintenance',
    url: 'https://bbmp.gov.in/',
    icon: Icons.location_city_outlined,
  );

  static const CivicPortal bwssbPortal = CivicPortal(
    id: 'bwssb',
    name: 'BWSSB Water & UGD Portal',
    shortLabel: 'BWSSB',
    subtitle: 'Cauvery Stage V water supply & underground drainage',
    url: 'https://bwssb.karnataka.gov.in/',
    icon: Icons.water_drop_outlined,
  );

  static const CivicPortal bescomPortal = CivicPortal(
    id: 'bescom',
    name: 'BESCOM Electricity Portal',
    shortLabel: 'BESCOM',
    subtitle: 'Electric poles, street power outages & transformers',
    url: 'https://bescom.karnataka.gov.in/',
    icon: Icons.bolt_outlined,
  );

  static const List<CivicPortal> allPortals = [
    bdaPortal,
    janaspandanaPortal,
    bbmpPortal,
    bwssbPortal,
    bescomPortal,
  ];

  static const String disclaimer =
      'Opens an external official government website. Arkavathi Connect '
      'is a private resident community app and is not affiliated with BDA, BBMP, '
      'BWSSB, or BESCOM.';

  static String buildComplaintDraft({
    required String siteNo,
    required String category,
    required String subject,
    required String description,
  }) {
    final lines = <String>[
      'Location: Arkavathi Layout (BDA, North Bengaluru 560064)',
      'Site No: $siteNo',
      if (category.trim().isNotEmpty) 'Category: ${category.trim()}',
      if (subject.trim().isNotEmpty) 'Issue: ${subject.trim()}',
      if (description.trim().isNotEmpty) 'Details: ${description.trim()}',
    ];
    return lines.join('\n');
  }

  static String draftFromComplaint(Complaint c) => buildComplaintDraft(
        siteNo: c.siteNo,
        category: c.category,
        subject: c.subject,
        description: c.description,
      );

  static Future<void> openPortal(
    BuildContext context, {
    CivicPortal portal = bdaPortal,
    String? draftText,
  }) async {
    final hasDraft = draftText != null && draftText.trim().isNotEmpty;
    if (hasDraft) {
      await Clipboard.setData(ClipboardData(text: draftText.trim()));
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasDraft
                ? 'Complaint details copied! Paste on ${portal.shortLabel}.'
                : 'Opening ${portal.name}...',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
    final uri = Uri.parse(portal.url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please open ${portal.url} in your browser.')),
        );
      }
    }
  }

  static void showPortalsSheet(
    BuildContext context, {
    Complaint? complaint,
    String? draftText,
  }) {
    final effectiveDraft =
        draftText ?? (complaint != null ? draftFromComplaint(complaint) : null);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Raise on Official BDA / Civic Website',
                style: AppTypography.displayTitle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                effectiveDraft != null
                    ? 'Your complaint details will be copied automatically so you can paste them on the official portal.'
                    : 'Choose the official website to submit your layout or civic complaint directly.',
                style: AppTypography.uiText(
                  fontSize: 12.5,
                  color: AppColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              for (final portal in allPortals)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: portal.id == 'bda' ? AppColors.chipBg : Colors.white,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: portal.id == 'bda'
                            ? AppColors.forest.withValues(alpha: 0.35)
                            : AppColors.border,
                      ),
                    ),
                    child: ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      leading: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: portal.id == 'bda'
                              ? AppColors.forest
                              : AppColors.chipBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          portal.icon,
                          size: 20,
                          color: portal.id == 'bda'
                              ? Colors.white
                              : AppColors.forest,
                        ),
                      ),
                      title: Text(
                        portal.name,
                        style: AppTypography.uiText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      subtitle: Text(
                        portal.subtitle,
                        style: AppTypography.uiText(
                          fontSize: 11.5,
                          color: AppColors.muted,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.open_in_new_rounded,
                        size: 18,
                        color: AppColors.forest,
                      ),
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        openPortal(
                          context,
                          portal: portal,
                          draftText: effectiveDraft,
                        );
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                disclaimer,
                style: AppTypography.uiText(
                  fontSize: 10.5,
                  color: AppColors.muted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
