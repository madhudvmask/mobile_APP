class PaidEntry {
  final String siteNo;
  final String ownerName;
  final String phone;
  final String photoUrl;
  final String photoAsset;
  final int amount;
  final int year;
  final String paidOn;
  final String paymentMode;
  final bool isPaid;
  final String plotStatus;

  const PaidEntry({
    required this.siteNo,
    required this.ownerName,
    required this.phone,
    this.photoUrl = '',
    this.photoAsset = 'assets/images/owner-default.png',
    required this.amount,
    required this.year,
    required this.paidOn,
    required this.paymentMode,
    required this.isPaid,
    this.plotStatus = 'Owner Occupied',
  });
}
