import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

/// Reusable UGC moderation dialog (Google Play User-Generated Content requirement).
Future<void> showReportContentDialog(
  BuildContext context, {
  required String contentType,
  required String contentId,
  required String contentTitle,
}) async {
  const reasons = [
    'Spam or broker / commercial listing',
    'Misleading or inaccurate details',
    'Inappropriate or abusive content',
    'Duplicate or expired post',
    'Other',
  ];

  String selectedReason = reasons.first;
  final detailsCtrl = TextEditingController();
  bool submitting = false;

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (dialogCtx, setState) => AlertDialog(
        title: const Text('Report Post'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Flag "$contentTitle" for Association Committee review:',
                style: AppTypography.uiText(
                  fontSize: 13,
                  color: AppColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              RadioGroup<String>(
                groupValue: selectedReason,
                onChanged: (v) {
                  if (v != null) setState(() => selectedReason = v);
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final reason in reasons)
                      RadioListTile<String>(
                        value: reason,
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          reason,
                          style: AppTypography.uiText(
                            fontSize: 13,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: detailsCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Additional details (optional)',
                  hintText: 'Tell the committee why this should be reviewed...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: submitting ? null : () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: submitting
                ? null
                : () async {
                    setState(() => submitting = true);
                    final token = context.read<AuthProvider>().token;
                    try {
                      if (token != null && token.isNotEmpty) {
                        await ApiService().postJson(
                          '/reports',
                          {
                            'contentType': contentType,
                            'contentId': contentId,
                            'contentTitle': contentTitle,
                            'reason': selectedReason,
                            'details': detailsCtrl.text.trim(),
                          },
                          token: token,
                        );
                      }
                      if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Report submitted. The Association Committee will review it shortly.',
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      setState(() => submitting = false);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Could not submit report: $e')),
                        );
                      }
                    }
                  },
            child: Text(submitting ? 'Sending...' : 'Submit Report'),
          ),
        ],
      ),
    ),
  );
  detailsCtrl.dispose();
}
