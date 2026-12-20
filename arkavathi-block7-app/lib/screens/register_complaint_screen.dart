import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/complaint_provider.dart';
import '../services/civic_portal_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import 'complaint_success_screen.dart';

/// Exact Register complaint screen matching approved PDF 11-register-complaint.
class RegisterComplaintScreen extends StatefulWidget {
  const RegisterComplaintScreen({super.key});

  @override
  State<RegisterComplaintScreen> createState() =>
      _RegisterComplaintScreenState();
}

class _RegisterComplaintScreenState extends State<RegisterComplaintScreen> {
  static const List<String> _categories = [
    'Water',
    'Roads',
    'Street lights',
    'Garbage',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  String _selectedCategory = 'Water';
  Uint8List? _photoBytes;
  String? _photoName;
  bool _submitting = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoName = picked.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick photo: $e')),
      );
    }
  }

  IconData _categoryIcon(String cat) {
    switch (cat) {
      case 'Water':
        return Icons.water_drop_rounded;
      case 'Roads':
        return Icons.add_road_rounded;
      case 'Street lights':
        return Icons.lightbulb_outline_rounded;
      case 'Garbage':
        return Icons.delete_outline_rounded;
      default:
        return Icons.report_problem_outlined;
    }
  }

  Color _categoryColor(String cat) {
    switch (cat) {
      case 'Water':
        return const Color(0xFF1E88E5);
      case 'Roads':
        return AppColors.forest;
      case 'Street lights':
        return const Color(0xFFE59B1A);
      case 'Garbage':
        return const Color(0xFF2E7D32);
      default:
        return AppColors.muted;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    setState(() => _submitting = true);
    try {
      final auth = context.read<AuthProvider>();
      final siteNo = auth.resident?.siteNo ?? '7B-218';

      var uploadedUrl = '';
      if (_photoBytes != null && _photoName != null) {
        uploadedUrl = (await auth.uploadPhotoBytes(
              bytes: _photoBytes!,
              filename: _photoName!,
              prefix: 'complaint-$siteNo',
            )) ??
            '';
      }
      if (!mounted) return;

      final complaint = await context.read<ComplaintProvider>().submitComplaint(
            category: _selectedCategory,
            subject: _subjectController.text,
            description: _descriptionController.text,
            siteNo: siteNo,
            token: auth.token,
            hasPhoto: _photoBytes != null,
            photoUrl: uploadedUrl,
          );
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ComplaintSuccessScreen(complaint: complaint),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final siteNo = context.watch<AuthProvider>().resident?.siteNo ?? '7B-218';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.forest,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.forest),
        title: Text(
          'Register complaint',
          style: AppTypography.uiText(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.forest,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Horizontal Arkavathi 7th Block Civic mark
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const ArkavathiCivicGlyph(
                    size: 40,
                    color: AppColors.forest,
                    filled: true,
                  ),
                  const SizedBox(width: 10),
                  Column(
                    children: [
                      Text(
                        'ARKAVATHI BLOCK 7',
                        style: AppTypography.displayTitle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                          color: AppColors.forest,
                          letterSpacing: 1.0,
                        ),
                      ),
                      Row(
                        children: [
                          Container(width: 24, height: 1, color: AppColors.muted),
                          const SizedBox(width: 8),
                          Text(
                            'BDA · JAKKUR',
                            style: AppTypography.uiText(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.forestSoft,
                              letterSpacing: 1.8,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(width: 24, height: 1, color: AppColors.muted),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 22),

              const _Label('Category'),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                items: _categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Row(
                          children: [
                            Icon(
                              _categoryIcon(c),
                              size: 18,
                              color: _categoryColor(c),
                            ),
                            const SizedBox(width: 10),
                            Text(c),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _selectedCategory = value);
                },
              ),
              const SizedBox(height: 6),
              Text(
                'Water / Roads / Street lights / Garbage / Other',
                style: AppTypography.uiText(
                  fontSize: 11.5,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 16),

              const _Label('Subject'),
              TextFormField(
                controller: _subjectController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Enter subject'),
                validator: (v) => v == null || v.trim().length < 4
                    ? 'Enter a brief subject'
                    : null,
              ),
              const SizedBox(height: 16),

              const _Label('Description'),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Describe the issue in detail',
                  alignLabelWithHint: true,
                ),
                validator: (v) => v == null || v.trim().length < 8
                    ? 'Describe the issue in detail'
                    : null,
              ),
              const SizedBox(height: 12),

              // Add photo (optional) dashed row matching PDF 11
              Row(
                children: [
                  Text(
                    'Add photo ',
                    style: AppTypography.uiText(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    '(optional)',
                    style: AppTypography.uiText(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _pickPhoto,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
                  decoration: BoxDecoration(
                    color: _photoBytes != null ? AppColors.chipBg : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _photoBytes != null
                          ? AppColors.forest
                          : const Color(0xFFC8D3CB),
                    ),
                  ),
                  child: Column(
                    children: [
                      if (_photoBytes != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            _photoBytes!,
                            height: 120,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _photoBytes != null
                                ? Icons.check_circle_outline
                                : Icons.photo_camera_outlined,
                            size: 20,
                            color: AppColors.forest,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _photoBytes != null
                                ? 'Change photo'
                                : 'Add photo',
                            style: AppTypography.uiText(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.forest,
                            ),
                          ),
                          if (_photoBytes != null) ...[
                            const SizedBox(width: 12),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _photoBytes = null;
                                  _photoName = null;
                                });
                              },
                              child: const Text(
                                'Remove',
                                style: TextStyle(color: AppColors.danger),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Text(
                    'Site ',
                    style: AppTypography.uiText(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    '(your property)',
                    style: AppTypography.uiText(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F5F3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'Site $siteNo',
                  style: AppTypography.uiText(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 22),

              FilledButton(
                onPressed: _submit,
                child: const Text('Submit to association'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  final hasTyped = _subjectController.text.trim().isNotEmpty ||
                      _descriptionController.text.trim().isNotEmpty;
                  final draft = hasTyped
                      ? CivicPortalHelper.buildComplaintDraft(
                          siteNo: siteNo,
                          category: _selectedCategory,
                          subject: _subjectController.text,
                          description: _descriptionController.text,
                        )
                      : null;
                  CivicPortalHelper.showPortalsSheet(
                    context,
                    draftText: draft,
                  );
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 17),
                label: const Text('Or raise on Official BDA Website'),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  'Committee will review in app · BDA/civic issues can also be filed directly on official govt portals',
                  textAlign: TextAlign.center,
                  style: AppTypography.uiText(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: AppTypography.uiText(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
