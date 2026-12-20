class PaymentRecord {
  final String id;
  final String receiptNo;
  final String siteNo;
  final String residentName;
  final int year;
  final int amount;
  final String paymentMode;
  final String utr;
  final String proofUrl;
  final String status;
  final String adminNote;
  final String createdAt;

  const PaymentRecord({
    required this.id,
    required this.receiptNo,
    required this.siteNo,
    required this.residentName,
    required this.year,
    required this.amount,
    required this.paymentMode,
    required this.utr,
    required this.proofUrl,
    required this.status,
    required this.adminNote,
    required this.createdAt,
  });

  factory PaymentRecord.fromJson(Map<String, dynamic> m) => PaymentRecord(
    id: (m['id'] ?? '').toString(),
    receiptNo: (m['receiptNo'] ?? '').toString(),
    siteNo: (m['siteNo'] ?? '').toString(),
    residentName: (m['residentName'] ?? '').toString(),
    year: (m['year'] is num) ? (m['year'] as num).toInt() : 2026,
    amount: (m['amount'] is num) ? (m['amount'] as num).toInt() : 1000,
    paymentMode: (m['paymentMode'] ?? 'UPI').toString(),
    utr: (m['utr'] ?? '').toString(),
    proofUrl: (m['proofUrl'] ?? '').toString(),
    status: (m['status'] ?? 'Pending').toString(),
    adminNote: (m['adminNote'] ?? '').toString(),
    createdAt: (m['createdAt'] ?? '').toString(),
  );
}

class LedgerEntry {
  final String id;
  final String type; // 'income' | 'expense'
  final String category;
  final String title;
  final int amount;
  final String month;
  final String date;
  final String notes;
  final String receiptUrl;

  const LedgerEntry({
    required this.id,
    required this.type,
    required this.category,
    required this.title,
    required this.amount,
    required this.month,
    required this.date,
    required this.notes,
    this.receiptUrl = '',
  });

  bool get isIncome => type.toLowerCase() == 'income';

  factory LedgerEntry.fromJson(Map<String, dynamic> m) => LedgerEntry(
    id: (m['id'] ?? '').toString(),
    type: (m['type'] ?? 'expense').toString(),
    category: (m['category'] ?? 'General').toString(),
    title: (m['title'] ?? '').toString(),
    amount: (m['amount'] is num) ? (m['amount'] as num).toInt() : 0,
    month: (m['month'] ?? '').toString(),
    date: (m['date'] ?? '').toString(),
    notes: (m['notes'] ?? '').toString(),
    receiptUrl: (m['receiptUrl'] ?? '').toString(),
  );
}

class LedgerSummary {
  final int totalIncome;
  final int totalExpense;
  final int netBalance;

  const LedgerSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.netBalance,
  });

  factory LedgerSummary.fromJson(Map<String, dynamic> m) => LedgerSummary(
    totalIncome: (m['totalIncome'] is num) ? (m['totalIncome'] as num).toInt() : 0,
    totalExpense: (m['totalExpense'] is num) ? (m['totalExpense'] as num).toInt() : 0,
    netBalance: (m['netBalance'] is num) ? (m['netBalance'] as num).toInt() : 0,
  );
}

class AssocDocument {
  final String id;
  final String title;
  final String category;
  final String description;
  final String fileUrl;
  final String uploadedAt;

  const AssocDocument({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.fileUrl,
    required this.uploadedAt,
  });

  factory AssocDocument.fromJson(Map<String, dynamic> m) => AssocDocument(
    id: (m['id'] ?? '').toString(),
    title: (m['title'] ?? '').toString(),
    category: (m['category'] ?? 'General').toString(),
    description: (m['description'] ?? '').toString(),
    fileUrl: (m['fileUrl'] ?? '').toString(),
    uploadedAt: (m['uploadedAt'] ?? '').toString(),
  );
}

class PollComment {
  final String siteNo;
  final String residentName;
  final int optionIndex;
  final String optionLabel;
  final String comment;
  final String votedAt;
  final int upvotesCount;
  final bool iUpvoted;

  const PollComment({
    required this.siteNo,
    required this.residentName,
    required this.optionIndex,
    required this.optionLabel,
    required this.comment,
    this.votedAt = '',
    this.upvotesCount = 0,
    this.iUpvoted = false,
  });

  PollComment copyWith({
    int? optionIndex,
    String? optionLabel,
    String? comment,
    int? upvotesCount,
    bool? iUpvoted,
  }) => PollComment(
    siteNo: siteNo,
    residentName: residentName,
    optionIndex: optionIndex ?? this.optionIndex,
    optionLabel: optionLabel ?? this.optionLabel,
    comment: comment ?? this.comment,
    votedAt: votedAt,
    upvotesCount: upvotesCount ?? this.upvotesCount,
    iUpvoted: iUpvoted ?? this.iUpvoted,
  );

  factory PollComment.fromJson(Map<String, dynamic> m) => PollComment(
    siteNo: (m['siteNo'] ?? '').toString(),
    residentName: (m['residentName'] ?? '').toString(),
    optionIndex: (m['optionIndex'] is num) ? (m['optionIndex'] as num).toInt() : 0,
    optionLabel: (m['optionLabel'] ?? '').toString(),
    comment: (m['comment'] ?? '').toString(),
    votedAt: (m['votedAt'] ?? '').toString(),
    upvotesCount: (m['upvotesCount'] is num) ? (m['upvotesCount'] as num).toInt() : 0,
    iUpvoted: m['iUpvoted'] == true,
  );
}

class CommunityPoll {
  final String id;
  final String question;
  final String description;
  final String category;
  final int quorumTarget;
  final bool hideResultsUntilVoted;
  final String outcomeSummary;
  final List<String> options;
  final List<int> counts;
  final int totalVotes;
  final String status;
  final String closesOn;
  final int? myVoteIndex;
  final String myComment;
  final List<PollComment> comments;

  const CommunityPoll({
    required this.id,
    required this.question,
    required this.description,
    this.category = 'Community',
    this.quorumTarget = 10,
    this.hideResultsUntilVoted = true,
    this.outcomeSummary = '',
    required this.options,
    required this.counts,
    required this.totalVotes,
    required this.status,
    required this.closesOn,
    this.myVoteIndex,
    this.myComment = '',
    this.comments = const [],
  });

  bool get isOpen => status.toLowerCase() == 'open';
  bool get hasVoted => myVoteIndex != null;
  bool get shouldShowResults => !isOpen || !hideResultsUntilVoted || hasVoted;
  double get quorumProgress =>
      quorumTarget > 0 ? (totalVotes / quorumTarget).clamp(0.0, 1.0) : 1.0;
  bool get quorumReached => totalVotes >= quorumTarget;

  int? get leadingOptionIndex {
    if (totalVotes <= 0 || counts.isEmpty) return null;
    int bestIdx = 0;
    int bestCount = counts[0];
    for (var i = 1; i < counts.length; i++) {
      if (counts[i] > bestCount) {
        bestCount = counts[i];
        bestIdx = i;
      }
    }
    return bestCount > 0 ? bestIdx : null;
  }

  CommunityPoll copyWith({
    List<int>? counts,
    int? totalVotes,
    String? status,
    int? myVoteIndex,
    String? myComment,
    List<PollComment>? comments,
    String? outcomeSummary,
  }) => CommunityPoll(
    id: id,
    question: question,
    description: description,
    category: category,
    quorumTarget: quorumTarget,
    hideResultsUntilVoted: hideResultsUntilVoted,
    outcomeSummary: outcomeSummary ?? this.outcomeSummary,
    options: options,
    counts: counts ?? this.counts,
    totalVotes: totalVotes ?? this.totalVotes,
    status: status ?? this.status,
    closesOn: closesOn,
    myVoteIndex: myVoteIndex ?? this.myVoteIndex,
    myComment: myComment ?? this.myComment,
    comments: comments ?? this.comments,
  );

  factory CommunityPoll.fromJson(Map<String, dynamic> m) => CommunityPoll(
    id: (m['id'] ?? '').toString(),
    question: (m['question'] ?? '').toString(),
    description: (m['description'] ?? '').toString(),
    category: (m['category'] ?? 'Community').toString(),
    quorumTarget: (m['quorumTarget'] is num) ? (m['quorumTarget'] as num).toInt() : 10,
    hideResultsUntilVoted: m['hideResultsUntilVoted'] != false,
    outcomeSummary: (m['outcomeSummary'] ?? '').toString(),
    options: (m['options'] is List)
        ? (m['options'] as List).map((e) => e.toString()).toList()
        : const [],
    counts: (m['counts'] is List)
        ? (m['counts'] as List)
            .map((e) => (e is num) ? e.toInt() : 0)
            .toList()
        : const [],
    totalVotes: (m['totalVotes'] is num) ? (m['totalVotes'] as num).toInt() : 0,
    status: (m['status'] ?? 'Open').toString(),
    closesOn: (m['closesOn'] ?? '').toString(),
    myVoteIndex: (m['myVoteIndex'] is num) ? (m['myVoteIndex'] as num).toInt() : null,
    myComment: (m['myComment'] ?? '').toString(),
    comments: (m['comments'] is List)
        ? (m['comments'] as List)
            .whereType<Map<String, dynamic>>()
            .map(PollComment.fromJson)
            .toList()
        : const [],
  );
}

class GalleryEvent {
  final String id;
  final String title;
  final String eventDate;
  final String location;
  final String category;
  final String description;
  final String photoUrl;

  const GalleryEvent({
    required this.id,
    required this.title,
    required this.eventDate,
    required this.location,
    required this.category,
    required this.description,
    this.photoUrl = '',
  });

  factory GalleryEvent.fromJson(Map<String, dynamic> m) => GalleryEvent(
    id: (m['id'] ?? '').toString(),
    title: (m['title'] ?? '').toString(),
    eventDate: (m['eventDate'] ?? '').toString(),
    location: (m['location'] ?? '').toString(),
    category: (m['category'] ?? 'Upcoming').toString(),
    description: (m['description'] ?? '').toString(),
    photoUrl: (m['photoUrl'] ?? '').toString(),
  );
}

class GatePass {
  final String id;
  final String passCode;
  final String siteNo;
  final String residentName;
  final String passType;
  final String visitorName;
  final String visitorPhone;
  final String vehicleNo;
  final String validDate;
  final String notes;
  final String status;

  const GatePass({
    required this.id,
    required this.passCode,
    required this.siteNo,
    required this.residentName,
    required this.passType,
    required this.visitorName,
    required this.visitorPhone,
    required this.vehicleNo,
    required this.validDate,
    required this.notes,
    required this.status,
  });

  factory GatePass.fromJson(Map<String, dynamic> m) => GatePass(
    id: (m['id'] ?? '').toString(),
    passCode: (m['passCode'] ?? '').toString(),
    siteNo: (m['siteNo'] ?? '').toString(),
    residentName: (m['residentName'] ?? '').toString(),
    passType: (m['passType'] ?? 'Visitor').toString(),
    visitorName: (m['visitorName'] ?? '').toString(),
    visitorPhone: (m['visitorPhone'] ?? '').toString(),
    vehicleNo: (m['vehicleNo'] ?? '').toString(),
    validDate: (m['validDate'] ?? '').toString(),
    notes: (m['notes'] ?? '').toString(),
    status: (m['status'] ?? 'Active').toString(),
  );
}

class PropertyListing {
  final String id;
  final String siteNo;
  final String ownerName;
  final String contactPhone;
  final String listingType; // 'For Rent' | 'For Sale'
  final String propertyType;
  final String title;
  final String price;
  final String dimensions;
  final String description;
  final String photoUrl;
  final List<String> photos;
  final String status; // 'Pending' | 'Approved' | 'Rejected' | 'Closed'
  final String adminNote;
  final String createdAt;

  const PropertyListing({
    required this.id,
    required this.siteNo,
    required this.ownerName,
    required this.contactPhone,
    required this.listingType,
    required this.propertyType,
    required this.title,
    required this.price,
    required this.dimensions,
    required this.description,
    this.photoUrl = '',
    this.photos = const [],
    required this.status,
    this.adminNote = '',
    this.createdAt = '',
  });

  bool get isForSale => listingType.toLowerCase().contains('sale');
  bool get isApproved => status.toLowerCase() == 'approved';
  bool get isPending => status.toLowerCase() == 'pending';
  bool get isClosed => status.toLowerCase() == 'closed';

  List<String> get galleryPhotos {
    final list = <String>[
      ...photos.where((u) => u.trim().isNotEmpty),
    ];
    if (photoUrl.trim().isNotEmpty && !list.contains(photoUrl.trim())) {
      list.insert(0, photoUrl.trim());
    }
    return list;
  }

  factory PropertyListing.fromJson(Map<String, dynamic> m) {
    final parsedPhotos = (m['photos'] is List)
        ? (m['photos'] as List)
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];
    final primary = (m['photoUrl'] ?? '').toString().trim();
    if (primary.isNotEmpty && !parsedPhotos.contains(primary)) {
      parsedPhotos.insert(0, primary);
    }
    return PropertyListing(
      id: (m['id'] ?? '').toString(),
      siteNo: (m['siteNo'] ?? '').toString(),
      ownerName: (m['ownerName'] ?? '').toString(),
      contactPhone: (m['contactPhone'] ?? '').toString(),
      listingType: (m['listingType'] ?? 'For Rent').toString(),
      propertyType: (m['propertyType'] ?? 'House / Floor').toString(),
      title: (m['title'] ?? '').toString(),
      price: (m['price'] ?? '').toString(),
      dimensions: (m['dimensions'] ?? '').toString(),
      description: (m['description'] ?? '').toString(),
      photoUrl: parsedPhotos.isNotEmpty ? parsedPhotos.first : primary,
      photos: parsedPhotos,
      status: (m['status'] ?? 'Pending').toString(),
      adminNote: (m['adminNote'] ?? '').toString(),
      createdAt: (m['createdAt'] ?? '').toString(),
    );
  }
}

class CommunityItem {
  final String id;
  final String siteNo;
  final String ownerName;
  final String contactPhone;
  final String category;
  final String condition;
  final String title;
  final String price;
  final String description;
  final String photoUrl;
  final List<String> photos;
  final String status; // 'Available' | 'Sold'
  final String createdAt;

  const CommunityItem({
    required this.id,
    required this.siteNo,
    required this.ownerName,
    required this.contactPhone,
    required this.category,
    required this.condition,
    required this.title,
    required this.price,
    required this.description,
    this.photoUrl = '',
    this.photos = const [],
    required this.status,
    this.createdAt = '',
  });

  bool get isSold => status.toLowerCase() == 'sold';
  bool get isFree =>
      price.trim().toLowerCase() == 'free' ||
      condition.trim().toLowerCase() == 'free' ||
      category.toLowerCase().contains('free');

  List<String> get galleryPhotos {
    final list = <String>[
      ...photos.where((u) => u.trim().isNotEmpty),
    ];
    if (photoUrl.trim().isNotEmpty && !list.contains(photoUrl.trim())) {
      list.insert(0, photoUrl.trim());
    }
    return list;
  }

  factory CommunityItem.fromJson(Map<String, dynamic> m) {
    final parsedPhotos = (m['photos'] is List)
        ? (m['photos'] as List)
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];
    final primary = (m['photoUrl'] ?? '').toString().trim();
    if (primary.isNotEmpty && !parsedPhotos.contains(primary)) {
      parsedPhotos.insert(0, primary);
    }
    return CommunityItem(
      id: (m['id'] ?? '').toString(),
      siteNo: (m['siteNo'] ?? '').toString(),
      ownerName: (m['ownerName'] ?? '').toString(),
      contactPhone: (m['contactPhone'] ?? '').toString(),
      category: (m['category'] ?? 'Other').toString(),
      condition: (m['condition'] ?? 'Gently Used').toString(),
      title: (m['title'] ?? '').toString(),
      price: (m['price'] ?? '').toString(),
      description: (m['description'] ?? '').toString(),
      photoUrl: parsedPhotos.isNotEmpty ? parsedPhotos.first : primary,
      photos: parsedPhotos,
      status: (m['status'] ?? 'Available').toString(),
      createdAt: (m['createdAt'] ?? '').toString(),
    );
  }
}
