class Resident {
  final String name;
  final String siteNo;
  final String phone;
  final bool isMaintenancePaid;
  final String photoUrl;
  final String plotStatus;
  final String email;
  final String alternatePhone;
  final String plotDimension;
  final String currentAddress;
  final String vehicleNo;
  final String familyMembers;
  final String ownershipProofUrl;
  final String approvalStatus;

  // Owner vs Rental Tenant fields
  final String role; // 'owner' | 'tenant'
  final String tenantId;
  final String floorUnit;
  final String validUntil;
  final String ownerName;
  final String approvedBy;

  const Resident({
    required this.name,
    required this.siteNo,
    required this.phone,
    required this.isMaintenancePaid,
    this.photoUrl = '',
    this.plotStatus = 'House Built · Owner',
    this.email = '',
    this.alternatePhone = '',
    this.plotDimension = '',
    this.currentAddress = '',
    this.vehicleNo = '',
    this.familyMembers = '',
    this.ownershipProofUrl = '',
    this.approvalStatus = 'Approved',
    this.role = 'owner',
    this.tenantId = '',
    this.floorUnit = '',
    this.validUntil = '',
    this.ownerName = '',
    this.approvedBy = '',
  });

  bool get isTenant => role.toLowerCase() == 'tenant';
  bool get isOwner => !isTenant;

  String get roleBadgeLabel => isTenant
      ? (floorUnit.isNotEmpty ? 'Tenant · $floorUnit' : 'Rental Tenant')
      : 'Verified Plot Owner';

  Resident copyWith({
    String? name,
    String? siteNo,
    String? phone,
    bool? isMaintenancePaid,
    String? photoUrl,
    String? plotStatus,
    String? email,
    String? alternatePhone,
    String? plotDimension,
    String? currentAddress,
    String? vehicleNo,
    String? familyMembers,
    String? ownershipProofUrl,
    String? approvalStatus,
    String? role,
    String? tenantId,
    String? floorUnit,
    String? validUntil,
    String? ownerName,
    String? approvedBy,
  }) {
    return Resident(
      name: name ?? this.name,
      siteNo: siteNo ?? this.siteNo,
      phone: phone ?? this.phone,
      isMaintenancePaid: isMaintenancePaid ?? this.isMaintenancePaid,
      photoUrl: photoUrl ?? this.photoUrl,
      plotStatus: plotStatus ?? this.plotStatus,
      email: email ?? this.email,
      alternatePhone: alternatePhone ?? this.alternatePhone,
      plotDimension: plotDimension ?? this.plotDimension,
      currentAddress: currentAddress ?? this.currentAddress,
      vehicleNo: vehicleNo ?? this.vehicleNo,
      familyMembers: familyMembers ?? this.familyMembers,
      ownershipProofUrl: ownershipProofUrl ?? this.ownershipProofUrl,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      role: role ?? this.role,
      tenantId: tenantId ?? this.tenantId,
      floorUnit: floorUnit ?? this.floorUnit,
      validUntil: validUntil ?? this.validUntil,
      ownerName: ownerName ?? this.ownerName,
      approvedBy: approvedBy ?? this.approvedBy,
    );
  }
}
