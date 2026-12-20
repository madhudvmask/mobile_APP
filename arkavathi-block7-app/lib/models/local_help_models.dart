class HelpRecommendation {
  final String id;
  final String siteNo;
  final String residentName;
  final String helperName;
  final String helperPhone;
  final String note;
  final String createdAt;

  const HelpRecommendation({
    required this.id,
    required this.siteNo,
    required this.residentName,
    required this.helperName,
    required this.helperPhone,
    this.note = '',
    this.createdAt = '',
  });

  factory HelpRecommendation.fromJson(Map<String, dynamic> json) {
    return HelpRecommendation(
      id: (json['id'] ?? '').toString(),
      siteNo: (json['siteNo'] ?? '').toString(),
      residentName: (json['residentName'] ?? 'Neighbor').toString(),
      helperName: (json['helperName'] ?? '').toString(),
      helperPhone: (json['helperPhone'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}

class HelpRequest {
  final String id;
  final String siteNo;
  final String postedByName;
  final String postedByRole; // 'owner' | 'tenant'
  final String contactPhone;
  final String category;
  final String jobType; // One-time | Part-time | Full-time
  final String urgency; // Urgent | This Week | Flexible
  final String title;
  final String budget;
  final String description;
  final String status; // Open | Filled
  final List<HelpRecommendation> recommendations;
  final String createdAt;
  final int ageDays;
  final int daysRemaining;
  final bool isExpired15Days;

  const HelpRequest({
    required this.id,
    required this.siteNo,
    required this.postedByName,
    this.postedByRole = 'owner',
    required this.contactPhone,
    required this.category,
    required this.jobType,
    required this.urgency,
    required this.title,
    this.budget = '',
    required this.description,
    this.status = 'Open',
    this.recommendations = const [],
    this.createdAt = '',
    this.ageDays = 0,
    this.daysRemaining = 15,
    this.isExpired15Days = false,
  });

  bool get isFilled => status == 'Filled';
  bool get isOpen => !isFilled;
  bool get isUrgent => urgency.toLowerCase() == 'urgent';

  HelpRequest copyWith({
    String? status,
    List<HelpRecommendation>? recommendations,
  }) {
    return HelpRequest(
      id: id,
      siteNo: siteNo,
      postedByName: postedByName,
      postedByRole: postedByRole,
      contactPhone: contactPhone,
      category: category,
      jobType: jobType,
      urgency: urgency,
      title: title,
      budget: budget,
      description: description,
      status: status ?? this.status,
      recommendations: recommendations ?? this.recommendations,
      createdAt: createdAt,
      ageDays: ageDays,
      daysRemaining: daysRemaining,
      isExpired15Days: isExpired15Days,
    );
  }

  factory HelpRequest.fromJson(Map<String, dynamic> json) {
    final recs = (json['recommendations'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(HelpRecommendation.fromJson)
        .toList();
    return HelpRequest(
      id: (json['id'] ?? '').toString(),
      siteNo: (json['siteNo'] ?? '').toString(),
      postedByName: (json['postedByName'] ?? 'Resident').toString(),
      postedByRole: (json['postedByRole'] ?? 'owner').toString(),
      contactPhone: (json['contactPhone'] ?? '').toString(),
      category: (json['category'] ?? 'Other').toString(),
      jobType: (json['jobType'] ?? 'One-time').toString(),
      urgency: (json['urgency'] ?? 'This Week').toString(),
      title: (json['title'] ?? '').toString(),
      budget: (json['budget'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      status: (json['status'] ?? 'Open').toString(),
      recommendations: recs,
      createdAt: (json['createdAt'] ?? '').toString(),
      ageDays: (json['ageDays'] as num?)?.toInt() ?? 0,
      daysRemaining: (json['daysRemaining'] as num?)?.toInt() ?? 15,
      isExpired15Days: json['isExpired15Days'] == true,
    );
  }
}

class LocalHelper {
  final String id;
  final String category;
  final String name;
  final String phone;
  final String availability; // On-Call | Available for Work
  final String experience;
  final String area;
  final String notes;
  final String addedBySiteNo;
  final String addedByName;
  final int vouchCount;
  final bool iVouched;
  final String createdAt;

  const LocalHelper({
    required this.id,
    required this.category,
    required this.name,
    required this.phone,
    this.availability = 'On-Call',
    this.experience = '',
    this.area = '',
    this.notes = '',
    this.addedBySiteNo = '',
    this.addedByName = '',
    this.vouchCount = 1,
    this.iVouched = false,
    this.createdAt = '',
  });

  bool get isAvailableForWork =>
      availability.toLowerCase().contains('available');

  LocalHelper copyWith({
    int? vouchCount,
    bool? iVouched,
  }) {
    return LocalHelper(
      id: id,
      category: category,
      name: name,
      phone: phone,
      availability: availability,
      experience: experience,
      area: area,
      notes: notes,
      addedBySiteNo: addedBySiteNo,
      addedByName: addedByName,
      vouchCount: vouchCount ?? this.vouchCount,
      iVouched: iVouched ?? this.iVouched,
      createdAt: createdAt,
    );
  }

  factory LocalHelper.fromJson(Map<String, dynamic> json) {
    return LocalHelper(
      id: (json['id'] ?? '').toString(),
      category: (json['category'] ?? 'Other').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      availability: (json['availability'] ?? 'On-Call').toString(),
      experience: (json['experience'] ?? '').toString(),
      area: (json['area'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      addedBySiteNo: (json['addedBySiteNo'] ?? '').toString(),
      addedByName: (json['addedByName'] ?? '').toString(),
      vouchCount: (json['vouchCount'] as num?)?.toInt() ?? 0,
      iVouched: json['iVouched'] == true,
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}
