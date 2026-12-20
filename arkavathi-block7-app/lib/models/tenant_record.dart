class TenantRecord {
  final String id;
  final String siteNo;
  final String ownerName;
  final String floorUnit;
  final String name;
  final String phone;
  final String email;
  final String vehicleNo;
  final String familyMembers;
  final String approvalStatus; // Pending | Approved | Vacated | Rejected
  final String approvedBy; // Owner | Admin
  final String validUntil;
  final String registeredAt;

  const TenantRecord({
    required this.id,
    required this.siteNo,
    required this.ownerName,
    required this.floorUnit,
    required this.name,
    required this.phone,
    this.email = '',
    this.vehicleNo = '',
    this.familyMembers = '',
    this.approvalStatus = 'Pending',
    this.approvedBy = '',
    this.validUntil = '',
    this.registeredAt = '',
  });

  bool get isPending => approvalStatus == 'Pending';
  bool get isApproved => approvalStatus == 'Approved';
  bool get isVacated => approvalStatus == 'Vacated';
  bool get isRejected => approvalStatus == 'Rejected';

  factory TenantRecord.fromJson(Map<String, dynamic> json) {
    return TenantRecord(
      id: (json['id'] ?? json['tenantId'] ?? '').toString(),
      siteNo: (json['siteNo'] ?? '').toString(),
      ownerName: (json['ownerName'] ?? '').toString(),
      floorUnit: (json['floorUnit'] ?? '').toString(),
      name: (json['name'] ?? 'Tenant').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      vehicleNo: (json['vehicleNo'] ?? '').toString(),
      familyMembers: (json['familyMembers'] ?? '').toString(),
      approvalStatus: (json['approvalStatus'] ?? 'Pending').toString(),
      approvedBy: (json['approvedBy'] ?? '').toString(),
      validUntil: (json['validUntil'] ?? '').toString(),
      registeredAt: (json['registeredAt'] ?? '').toString(),
    );
  }

  TenantRecord copyWith({
    String? floorUnit,
    String? approvalStatus,
    String? approvedBy,
    String? validUntil,
  }) {
    return TenantRecord(
      id: id,
      siteNo: siteNo,
      ownerName: ownerName,
      floorUnit: floorUnit ?? this.floorUnit,
      name: name,
      phone: phone,
      email: email,
      vehicleNo: vehicleNo,
      familyMembers: familyMembers,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      approvedBy: approvedBy ?? this.approvedBy,
      validUntil: validUntil ?? this.validUntil,
      registeredAt: registeredAt,
    );
  }
}
