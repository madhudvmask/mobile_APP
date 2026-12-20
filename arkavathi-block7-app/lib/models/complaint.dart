class Complaint {
  final String id;
  final String category;
  final String subject;
  final String description;
  final String siteNo;
  final DateTime createdAt;
  final String status;
  final String adminRemark;
  final bool hasPhoto;
  final String photoUrl;

  const Complaint({
    required this.id,
    required this.category,
    required this.subject,
    required this.description,
    required this.siteNo,
    required this.createdAt,
    this.status = 'Submitted',
    this.adminRemark = '',
    this.hasPhoto = false,
    this.photoUrl = '',
  });

  factory Complaint.fromJson(Map<String, dynamic> json) {
    final photoUrl = (json['photoUrl'] ?? '').toString();
    return Complaint(
      id: (json['id'] ?? '').toString(),
      category: (json['category'] ?? 'Other').toString(),
      subject: (json['subject'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      siteNo: (json['siteNo'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      status: (json['status'] ?? 'Submitted').toString(),
      adminRemark: (json['adminRemark'] ?? '').toString(),
      hasPhoto:
          json['hasPhoto'].toString().toUpperCase() == 'TRUE' ||
          photoUrl.isNotEmpty,
      photoUrl: photoUrl,
    );
  }
}
