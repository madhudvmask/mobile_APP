import 'package:flutter/foundation.dart';
import '../models/complaint.dart';
import '../services/api_service.dart';

class ComplaintProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  List<Complaint> _complaints = [
    Complaint(
      id: 'CG-1038',
      category: 'Street lights',
      subject: 'Corner street light flickering near Block A park',
      description: 'Pole #14 light goes off after 9 PM every night.',
      siteNo: '7B-218',
      createdAt: DateTime(2026, 12, 3),
      status: 'In Progress',
      adminRemark: 'Electrician scheduled for inspection tomorrow morning.',
    ),
  ];

  int _nextNumber = 1042;

  List<Complaint> get complaints => List.unmodifiable(_complaints);

  Future<void> loadMyComplaints({required String? token}) async {
    if (token == null || token.isEmpty) return;
    try {
      final data = await _api.getJson('/complaints/mine', token: token);
      if (data['complaints'] is List) {
        _complaints = (data['complaints'] as List)
            .map((raw) => Complaint.fromJson(raw as Map<String, dynamic>))
            .toList();
        notifyListeners();
      }
    } catch (_) {
      // Offline fallback: keep local list
    }
  }

  Future<Complaint> submitComplaint({
    required String category,
    required String subject,
    required String description,
    required String siteNo,
    String? token,
    bool hasPhoto = false,
    String photoUrl = '',
  }) async {
    if (token != null && token.isNotEmpty) {
      try {
        final data = await _api.postJson(
          '/complaints',
          {
            'category': category,
            'subject': subject.trim(),
            'description': description.trim(),
            'hasPhoto': hasPhoto || photoUrl.isNotEmpty,
            'photoUrl': photoUrl,
          },
          token: token,
        );
        final created = Complaint.fromJson(
          data['complaint'] as Map<String, dynamic>,
        );
        _complaints = [created, ..._complaints];
        notifyListeners();
        return created;
      } catch (_) {
        // Fall through to local creation if server is unreachable
      }
    }

    final complaint = Complaint(
      id: 'CG-${_nextNumber++}',
      category: category,
      subject: subject.trim(),
      description: description.trim(),
      siteNo: siteNo,
      createdAt: DateTime.now(),
      status: 'Submitted',
      hasPhoto: hasPhoto || photoUrl.isNotEmpty,
      photoUrl: photoUrl,
    );
    _complaints = [complaint, ..._complaints];
    notifyListeners();
    return complaint;
  }
}
