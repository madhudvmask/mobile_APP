import 'package:flutter/foundation.dart';
import '../data/mock_data.dart';
import '../models/bda_update.dart';
import '../models/community_models.dart';
import '../models/contact_person.dart';
import '../models/local_help_models.dart';
import '../models/notice.dart';
import '../models/paid_entry.dart';
import '../services/api_service.dart';

/// Holds live layout data loaded from the Arkavathi Block 7 backend (/api/bootstrap).
/// Falls back cleanly to local defaults when offline.
class LayoutProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  bool _isConnected = false;
  bool _loading = false;

  List<BdaUpdate> _bdaUpdates = List.of(MockData.bdaUpdates);
  List<Notice> _notices = List.of(MockData.notices);
  List<ContactPerson> _members = List.of(MockData.associationMembers);
  List<ContactPerson> _quickContacts = List.of(MockData.quickContacts);
  List<ServiceContact> _services = List.of(MockData.services);
  List<ContactPerson> _emergencyContacts = List.of(MockData.emergencyContacts);
  List<String> _rules = List.of(MockData.rules);
  List<PaidEntry> _paidList = List.of(MockData.paidList);
  Map<String, String> _settings = const {
    'infraRoads': '78',
    'infraWater': '65',
    'infraUgd': '72',
    'infraLights': '85',
    'infraPark': '60',
  };

  List<LedgerEntry> _ledger = const [
    LedgerEntry(
      id: 'led-1',
      type: 'income',
      category: 'Voluntary Fund',
      title: 'Voluntary Civic Liaison Contributions (Q4)',
      amount: 32000,
      month: 'Dec 2026',
      date: '01 Dec 2026',
      notes: 'Contributed by 32 plot owners',
    ),
    LedgerEntry(
      id: 'led-2',
      type: 'expense',
      category: 'Civic Clean-up',
      title: 'JCB Clearing of Approach Road & Park Perimeter',
      amount: 14500,
      month: 'Dec 2026',
      date: '04 Dec 2026',
      notes: 'Pre-asphalting clearing work',
    ),
  ];
  LedgerSummary _ledgerSummary = const LedgerSummary(
    totalIncome: 32000,
    totalExpense: 14500,
    netBalance: 17500,
  );
  List<AssocDocument> _documents = const [
    AssocDocument(
      id: 'doc-1',
      title: 'BBMP e-Khata (e-Aasthi) Step-by-Step Checklist',
      category: 'e-Khata & BBMP',
      description: 'Required BDA Allotment, Possession, Sale Deed & EC documents for smooth e-Khata migration.',
      fileUrl: 'https://bbmpeaasthi.karnataka.gov.in/',
      uploadedAt: '08 Dec 2026',
    ),
    AssocDocument(
      id: 'doc-2',
      title: 'BDA Arkavathi Official Portal & Circulars',
      category: 'BDA Circulars',
      description: 'Direct access to Bengaluru Development Authority official notices & e-Services.',
      fileUrl: 'https://bdabangalore.org/',
      uploadedAt: '01 Dec 2026',
    ),
  ];
  List<CommunityPoll> _polls = const [
    CommunityPoll(
      id: 'poll-1',
      question: 'Top civic priority for our next BDA North Division representation?',
      description: 'One vote per BDA site number. Top choice leads our joint memorandum to BDA & BBMP.',
      category: 'BDA Liaison',
      quorumTarget: 15,
      hideResultsUntilVoted: true,
      options: [
        'Complete 4th–8th Main asphalting',
        'Speed up Cauvery Stage V connections',
        'Develop 7th Block Civic Park',
        'Additional LED streetlights on Cross roads',
      ],
      counts: [2, 1, 0, 0],
      totalVotes: 3,
      status: 'Open',
      closesOn: '18 Dec 2026',
      comments: [
        PollComment(
          siteNo: '7B-104',
          residentName: 'Nandini Deshpande',
          optionIndex: 0,
          optionLabel: 'Complete 4th–8th Main asphalting',
          comment: 'Asphalting 4th–8th Main will immediately make construction & daily commute dust-free.',
          upvotesCount: 2,
        ),
        PollComment(
          siteNo: '7B-315',
          residentName: 'Manjunath Swamy',
          optionIndex: 1,
          optionLabel: 'Speed up Cauvery Stage V connections',
          comment: 'Houses already moving in urgently need Cauvery feeder lines over water tankers.',
          upvotesCount: 1,
        ),
        PollComment(
          siteNo: '7B-402',
          residentName: 'Deepak Kulkarni',
          optionIndex: 0,
          optionLabel: 'Complete 4th–8th Main asphalting',
          comment: 'Roads + SWD slabs first before next rains!',
          upvotesCount: 1,
        ),
      ],
    ),
    CommunityPoll(
      id: 'poll-2',
      question: 'Best weekend slot for Block 7 e-Khata & Tax Help Desk?',
      description: 'Volunteer document experts will assist owners with BBMP e-Aasthi uploads.',
      category: 'e-Khata Camp',
      quorumTarget: 12,
      hideResultsUntilVoted: true,
      options: ['Saturday · 10 AM – 1 PM', 'Sunday · 10 AM – 1 PM', 'Sunday · 4 PM – 6:30 PM'],
      counts: [0, 1, 0],
      totalVotes: 1,
      status: 'Open',
      closesOn: '22 Dec 2026',
      comments: [
        PollComment(
          siteNo: '7B-104',
          residentName: 'Nandini Deshpande',
          optionIndex: 1,
          optionLabel: 'Sunday · 10 AM – 1 PM',
          comment: 'Sunday morning makes it easy for owners staying across Bengaluru to attend.',
          upvotesCount: 1,
        ),
      ],
    ),
    CommunityPoll(
      id: 'poll-3',
      question: 'Joint petition to BBMP Ward 5 for 24 LED lamps along 1st–5th Cross?',
      description: 'Collected site signatures to prioritize dark stretches connecting to Jakkur Main Road.',
      category: 'Streetlights',
      quorumTarget: 12,
      hideResultsUntilVoted: false,
      outcomeSummary: 'Approved & Completed! BBMP Ward 5 installed 24 LED streetlamps across 1st–5th Cross in Nov 2026.',
      options: ['Yes, submit joint petition', 'Cover only main approach road first', 'Wait for BESCOM cable upgrade'],
      counts: [3, 0, 0],
      totalVotes: 3,
      status: 'Closed',
      closesOn: '25 Nov 2026',
      myVoteIndex: 0,
      myComment: 'Happy to co-sign and follow up at Ward 5 office.',
      comments: [
        PollComment(
          siteNo: '7B-104',
          residentName: 'Nandini Deshpande',
          optionIndex: 0,
          optionLabel: 'Yes, submit joint petition',
          comment: 'Essential for evening safety near the Jakkur approach road.',
          upvotesCount: 2,
          iUpvoted: true,
        ),
        PollComment(
          siteNo: '7B-218',
          residentName: 'Raghavendra Rao',
          optionIndex: 0,
          optionLabel: 'Yes, submit joint petition',
          comment: 'Happy to co-sign and follow up at Ward 5 office.',
          upvotesCount: 1,
        ),
      ],
    ),
  ];
  List<GalleryEvent> _events = const [
    GalleryEvent(
      id: 'evt-1',
      title: 'Block 7 Owners Meet & e-Khata Help Camp',
      eventDate: '14 Dec 2026 · 10:00 AM',
      location: '7th Block Civic Park, Jakkur',
      category: 'Upcoming',
      description: 'Quarterly BDA progress review, road asphalting alignment, and BBMP e-Khata document support.',
    ),
    GalleryEvent(
      id: 'evt-2',
      title: 'Jakkur Lake & Block 7 Avenue Plantation Drive',
      eventDate: '15 Aug 2026',
      location: '1st – 4th Main, Arkavathi 7th Block',
      category: 'Progress',
      description: 'Plot owners and families planted 65 native Honge & Neem saplings along the 40-ft avenue roads.',
    ),
  ];
  List<PaymentRecord> _myPayments = [];
  List<GatePass> _myGatePasses = [];
  List<PropertyListing> _propertyListings = const [
    PropertyListing(
      id: 'lst-1',
      siteNo: '7B-104',
      ownerName: 'Nandini Deshpande',
      contactPhone: '9845112202',
      listingType: 'For Sale',
      propertyType: 'BDA Residential Plot',
      title: '40 × 60 East-Facing Clear Title BDA Site (Block 7)',
      price: '₹2.65 Cr (Direct Owner)',
      dimensions: '2,400 sq.ft (40×60) · East Facing · 40 ft Road',
      description: 'Original BDA allotted clear-title site with Absolute Sale Deed & BBMP A-Khata near Jakkur Main Road.',
      status: 'Approved',
    ),
    PropertyListing(
      id: 'lst-2',
      siteNo: '7B-402',
      ownerName: 'Deepak Kulkarni',
      contactPhone: '9845112204',
      listingType: 'For Rent',
      propertyType: 'Independent Floor',
      title: 'Newly Built 2 BHK First Floor near Jakkur Aerodrome Rd',
      price: '₹21,000 / month',
      dimensions: '1,150 sq.ft · North Facing · Covered Car Parking',
      description: 'Spacious modular kitchen 2 BHK with borewell + Cauvery provision and 10 min commute to Manyata Tech Park.',
      status: 'Approved',
    ),
  ];
  List<CommunityItem> _communityItems = const [
    CommunityItem(
      id: 'itm-1',
      siteNo: '7B-315',
      ownerName: 'Manjunath Swamy',
      contactPhone: '9845112203',
      category: 'Construction & Home',
      condition: 'Like New',
      title: 'Surplus Kajaria Vitrified Floor Tiles (18 Boxes)',
      price: '₹7,200 (All 18 boxes)',
      description: 'Unused 2×4 ft matte ivory vitrified tiles left over from our Block 7 construction.',
      status: 'Available',
    ),
    CommunityItem(
      id: 'itm-2',
      siteNo: '7B-218',
      ownerName: 'Raghavendra Rao',
      contactPhone: '9845112201',
      category: 'Cycles & Fitness',
      condition: 'Gently Used',
      title: 'Firefox Hybrid Cycle (21-Speed) for Jakkur Lake Rides',
      price: '₹6,800',
      description: 'Lightweight alloy frame hybrid cycle with disc brakes. Serviced recently.',
      status: 'Available',
    ),
  ];

  List<HelpRequest> _helpRequests = const [
    HelpRequest(
      id: 'hlp-1',
      siteNo: '7B-218',
      postedByName: 'Raghavendra Rao',
      postedByRole: 'owner',
      contactPhone: '9845112201',
      category: 'Nanny / Maid',
      jobType: 'Full-time',
      urgency: 'This Week',
      title: 'Need Reliable Nanny / Babysitter (9 AM – 6 PM)',
      budget: '₹14,000 – ₹16,000 / mo',
      description: 'Looking for an experienced Kannada or Hindi speaking nanny near 3rd Cross, 7th Block.',
      status: 'Open',
      ageDays: 2,
      daysRemaining: 13,
      recommendations: [
        HelpRecommendation(
          id: 'rec-1',
          siteNo: '7B-104',
          residentName: 'Nandini Deshpande',
          helperName: 'Lakshmi Devi',
          helperPhone: '9845223311',
          note: 'Very caring and punctual — worked with our neighbor near 2nd Cross.',
        ),
      ],
    ),
    HelpRequest(
      id: 'hlp-2',
      siteNo: '7B-402',
      postedByName: 'Arun Prakash',
      postedByRole: 'tenant',
      contactPhone: '9880112233',
      category: 'Plumber',
      jobType: 'One-time',
      urgency: 'Urgent',
      title: 'Overhead Tank & Solar Water Heater Leak Repair',
      budget: 'Standard visit',
      description: 'Need a reliable local plumber today/tomorrow for solar geyser valve replacement.',
      status: 'Open',
      ageDays: 1,
      daysRemaining: 14,
    ),
    HelpRequest(
      id: 'hlp-3',
      siteNo: '7B-104',
      postedByName: 'Nandini Deshpande',
      postedByRole: 'owner',
      contactPhone: '9845112202',
      category: 'Driver',
      jobType: 'Full-time',
      urgency: 'Flexible',
      title: 'Experienced Car Driver (Mon–Sat, Jakkur to Manyata)',
      budget: '₹18,000 / mo',
      description: 'Looking for a calm, non-smoking driver for daily office drop/pick-up to Manyata Tech Park.',
      status: 'Open',
      ageDays: 4,
      daysRemaining: 11,
    ),
  ];

  List<LocalHelper> _localHelpers = const [
    LocalHelper(
      id: 'lhp-1',
      category: 'Plumber',
      name: 'Raju (Jakkur Plumbing Works)',
      phone: '9845334455',
      availability: 'On-Call',
      experience: '12+ yrs · Sump, motor, solar geyser & Cauvery line',
      area: 'Jakkur & Arkavathi 7th Block',
      notes: 'Prompt response, carries spare CPVC fittings and reasonable labor charges.',
      addedBySiteNo: '7B-218',
      addedByName: 'Raghavendra Rao',
      vouchCount: 4,
      iVouched: false,
    ),
    LocalHelper(
      id: 'lhp-2',
      category: 'Nanny / Maid',
      name: 'Lakshmi Devi',
      phone: '9845223311',
      availability: 'Available for Work',
      experience: '8 yrs · Infant care, toddler care & light veg cooking',
      area: 'Arkavathi 7th Block & Sampigehalli',
      notes: 'Available 9 AM – 5 PM slot starting immediately.',
      addedBySiteNo: '7B-104',
      addedByName: 'Nandini Deshpande',
      vouchCount: 2,
      iVouched: false,
    ),
    LocalHelper(
      id: 'lhp-3',
      category: 'Electrician',
      name: 'Santosh Electricals',
      phone: '9900445566',
      availability: 'On-Call',
      experience: '10 yrs · BESCOM meter, inverter, EV charger & house wiring',
      area: 'Jakkur, Thanisandra & 7th Block',
      notes: 'Clean wiring work and handles EV home charger installations.',
      addedBySiteNo: '7B-315',
      addedByName: 'Manjunath Swamy',
      vouchCount: 3,
      iVouched: false,
    ),
    LocalHelper(
      id: 'lhp-4',
      category: 'Driver',
      name: 'Suresh Gowda',
      phone: '9886778899',
      availability: 'Available for Work',
      experience: '9 yrs · Manual & Automatic cars, Airport & Manyata routes',
      area: 'Jakkur / Yelahanka',
      notes: 'Valid DL & Aadhaar verified by Site 7B-402.',
      addedBySiteNo: '7B-402',
      addedByName: 'Deepak Kulkarni',
      vouchCount: 2,
      iVouched: false,
    ),
  ];

  bool get isConnected => _isConnected;
  bool get loading => _loading;
  List<BdaUpdate> get bdaUpdates => _bdaUpdates;
  List<Notice> get notices => _notices;
  List<ContactPerson> get members => _members;
  List<ContactPerson> get quickContacts => _quickContacts;
  List<ServiceContact> get services => _services;
  List<ContactPerson> get emergencyContacts => _emergencyContacts;
  List<String> get rules => _rules;
  List<PaidEntry> get paidList => _paidList;
  Map<String, String> get settings => _settings;
  List<LedgerEntry> get ledger => _ledger;
  LedgerSummary get ledgerSummary => _ledgerSummary;
  List<AssocDocument> get documents => _documents;
  List<CommunityPoll> get polls => _polls;
  List<GalleryEvent> get events => _events;
  List<PaymentRecord> get myPayments => _myPayments;
  List<GatePass> get myGatePasses => _myGatePasses;
  List<PropertyListing> get propertyListings => _propertyListings;
  List<CommunityItem> get communityItems => _communityItems;
  List<HelpRequest> get helpRequests => _helpRequests;
  List<LocalHelper> get localHelpers => _localHelpers;

  Future<void> refresh({String? token}) async {
    _loading = true;
    notifyListeners();
    try {
      final data = await _api.getJson('/bootstrap', token: token);
      _isConnected = true;

      if (data['settings'] is Map) {
        _settings = (data['settings'] as Map).map(
          (k, v) => MapEntry(k.toString(), v.toString()),
        );
      }

      if (data['bdaUpdates'] is List) {
        _bdaUpdates = (data['bdaUpdates'] as List)
            .whereType<Map<String, dynamic>>()
            .map(BdaUpdate.fromJson)
            .toList();
      }

      if (data['notices'] is List) {
        _notices = (data['notices'] as List).map((raw) {
          final m = raw as Map<String, dynamic>;
          return Notice(
            id: (m['id'] ?? '').toString(),
            title: (m['title'] ?? '').toString(),
            summary: (m['summary'] ?? '').toString(),
            body: (m['body'] ?? '').toString(),
            date: (m['date'] ?? '').toString(),
            category: _parseCategory((m['category'] ?? '').toString()),
            location: (m['location'] ?? '').toString().isEmpty
                ? null
                : m['location'].toString(),
          );
        }).toList();
      }

      if (data['members'] is List) {
        _members = (data['members'] as List).map((raw) {
          final m = raw as Map<String, dynamic>;
          return ContactPerson(
            role: (m['role'] ?? '').toString(),
            name: (m['name'] ?? '').toString(),
            phone: (m['phone'] ?? '').toString(),
            description: (m['description'] ?? '').toString(),
            photoUrl: (m['photoUrl'] ?? '').toString(),
          );
        }).toList();
      }

      if (data['contacts'] is List) {
        final rawContacts = (data['contacts'] as List)
            .cast<Map<String, dynamic>>();
        _quickContacts = rawContacts
            .where((c) => c['group'] == 'quick')
            .map(
              (c) => ContactPerson(
                role: (c['title'] ?? '').toString(),
                name: (c['detail'] ?? '').toString(),
                phone: (c['phone'] ?? '').toString(),
              ),
            )
            .toList();
        _services = rawContacts
            .where((c) => c['group'] == 'service')
            .map(
              (c) => ServiceContact(
                id: (c['id'] ?? '').toString(),
                title: (c['title'] ?? '').toString(),
                detail: (c['detail'] ?? '').toString(),
                phone: (c['phone'] ?? '').toString(),
                note: (c['note'] ?? '').toString(),
              ),
            )
            .toList();
        _emergencyContacts = rawContacts
            .where((c) => c['group'] == 'emergency')
            .map(
              (c) => ContactPerson(
                role: (c['title'] ?? '').toString(),
                name: (c['detail'] ?? '').toString(),
                phone: (c['phone'] ?? '').toString(),
              ),
            )
            .toList();
      }

      if (data['rules'] is List) {
        _rules = (data['rules'] as List)
            .map((raw) => ((raw as Map<String, dynamic>)['text'] ?? '').toString())
            .where((t) => t.isNotEmpty)
            .toList();
      }

      if (data['paidList'] is List) {
        _paidList = (data['paidList'] as List).map((raw) {
          final m = raw as Map<String, dynamic>;
          final isPaid = m['isPaid'] == true;
          return PaidEntry(
            siteNo: (m['siteNo'] ?? '').toString(),
            ownerName: (m['name'] ?? '').toString(),
            phone: (m['phone'] ?? '').toString(),
            photoUrl: (m['photoUrl'] ?? '').toString(),
            amount: (m['amount'] is num) ? (m['amount'] as num).toInt() : 1000,
            year: (m['year'] is num) ? (m['year'] as num).toInt() : 2026,
            paidOn: (m['paidOn'] ?? 'Pending').toString(),
            paymentMode: isPaid ? 'Recorded by Association' : '—',
            isPaid: isPaid,
            plotStatus: (m['plotStatus'] ?? 'Owner Occupied').toString(),
          );
        }).toList();
      }

      if (data['ledger'] is List) {
        _ledger = (data['ledger'] as List)
            .map((e) => LedgerEntry.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (data['ledgerSummary'] is Map<String, dynamic>) {
        _ledgerSummary = LedgerSummary.fromJson(
          data['ledgerSummary'] as Map<String, dynamic>,
        );
      }
      if (data['documents'] is List) {
        _documents = (data['documents'] as List)
            .map((e) => AssocDocument.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (data['polls'] is List) {
        _polls = (data['polls'] as List)
            .map((e) => CommunityPoll.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (data['events'] is List) {
        _events = (data['events'] as List)
            .map((e) => GalleryEvent.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (data['propertyListings'] is List) {
        _propertyListings = (data['propertyListings'] as List)
            .map((e) => PropertyListing.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (data['communityItems'] is List) {
        _communityItems = (data['communityItems'] as List)
            .map((e) => CommunityItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (data['helpRequests'] is List) {
        _helpRequests = (data['helpRequests'] as List)
            .map((e) => HelpRequest.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (data['localHelpers'] is List) {
        _localHelpers = (data['localHelpers'] as List)
            .map((e) => LocalHelper.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      _isConnected = false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> votePoll({
    required String pollId,
    required int optionIndex,
    String? comment,
    required String? token,
    String localSiteNo = '',
    String localResidentName = '',
  }) async {
    final trimmedComment = comment?.trim();
    if (token != null && token.isNotEmpty && !ApiService.disableNetwork) {
      try {
        final payload = <String, dynamic>{'optionIndex': optionIndex};
        if (comment != null) {
          payload['comment'] = trimmedComment ?? '';
        }
        final data = await _api.postJson(
          '/polls/$pollId/vote',
          payload,
          token: token,
        );
        if (data['poll'] is Map<String, dynamic>) {
          final updated = CommunityPoll.fromJson(data['poll'] as Map<String, dynamic>);
          _polls = _polls.map((p) => p.id == pollId ? updated : p).toList();
          notifyListeners();
          return true;
        }
      } catch (_) {
        // Fall through to offline demo update below if server unreachable.
      }
    }

    // Offline / demo fallback so interactive voting still works seamlessly.
    final idx = _polls.indexWhere((p) => p.id == pollId);
    if (idx == -1) return false;
    final poll = _polls[idx];
    if (!poll.isOpen || optionIndex < 0 || optionIndex >= poll.options.length) {
      return false;
    }

    final nextCounts = List<int>.from(poll.counts);
    while (nextCounts.length < poll.options.length) {
      nextCounts.add(0);
    }
    int nextTotal = poll.totalVotes;
    if (poll.myVoteIndex != null &&
        poll.myVoteIndex! >= 0 &&
        poll.myVoteIndex! < nextCounts.length) {
      nextCounts[poll.myVoteIndex!] = (nextCounts[poll.myVoteIndex!] - 1).clamp(0, 99999);
    } else {
      nextTotal += 1;
    }
    nextCounts[optionIndex] = nextCounts[optionIndex] + 1;

    final nextComment = comment != null ? (trimmedComment ?? '') : poll.myComment;
    final siteKey = localSiteNo.trim().isNotEmpty ? localSiteNo.trim().toUpperCase() : 'MY SITE';
    final nextComments = poll.comments
        .where((c) => c.siteNo.toUpperCase() != siteKey)
        .toList();
    if (nextComment.isNotEmpty) {
      nextComments.insert(
        0,
        PollComment(
          siteNo: siteKey,
          residentName: localResidentName.trim().isNotEmpty
              ? localResidentName.trim()
              : 'Site $siteKey',
          optionIndex: optionIndex,
          optionLabel: poll.options[optionIndex],
          comment: nextComment,
          votedAt: DateTime.now().toIso8601String(),
          upvotesCount: 0,
          iUpvoted: false,
        ),
      );
    }

    final updated = poll.copyWith(
      counts: nextCounts,
      totalVotes: nextTotal,
      myVoteIndex: optionIndex,
      myComment: nextComment,
      comments: nextComments,
    );
    _polls = _polls.map((p) => p.id == pollId ? updated : p).toList();
    notifyListeners();
    return true;
  }

  Future<bool> togglePollCommentAgree({
    required String pollId,
    required String commentSiteNo,
    required String? token,
  }) async {
    if (token != null && token.isNotEmpty && !ApiService.disableNetwork) {
      try {
        final data = await _api.postJson(
          '/polls/$pollId/comments/${Uri.encodeComponent(commentSiteNo)}/agree',
          const {},
          token: token,
        );
        if (data['poll'] is Map<String, dynamic>) {
          final updated = CommunityPoll.fromJson(data['poll'] as Map<String, dynamic>);
          _polls = _polls.map((p) => p.id == pollId ? updated : p).toList();
          notifyListeners();
          return true;
        }
      } catch (_) {
        // Fall through to local toggle.
      }
    }

    final idx = _polls.indexWhere((p) => p.id == pollId);
    if (idx == -1) return false;
    final poll = _polls[idx];
    final targetKey = commentSiteNo.trim().toUpperCase();
    final updatedComments = poll.comments.map((c) {
      if (c.siteNo.toUpperCase() != targetKey) return c;
      final nextUpvoted = !c.iUpvoted;
      final nextCount = nextUpvoted ? c.upvotesCount + 1 : (c.upvotesCount - 1).clamp(0, 99999);
      return c.copyWith(iUpvoted: nextUpvoted, upvotesCount: nextCount);
    }).toList();
    _polls = _polls
        .map((p) => p.id == pollId ? p.copyWith(comments: updatedComments) : p)
        .toList();
    notifyListeners();
    return true;
  }

  Future<void> loadMyPayments(String? token) async {
    if (token == null || token.isEmpty) return;
    try {
      final data = await _api.getJson('/payments/mine', token: token);
      if (data['payments'] is List) {
        _myPayments = (data['payments'] as List)
            .map((e) => PaymentRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<PaymentRecord?> submitPaymentProof({
    required String paymentMode,
    required String utr,
    String proofUrl = '',
    required String? token,
  }) async {
    if (token == null || token.isEmpty) return null;
    final data = await _api.postJson(
      '/payments/submit',
      {'paymentMode': paymentMode, 'utr': utr, 'proofUrl': proofUrl},
      token: token,
    );
    if (data['payment'] is Map<String, dynamic>) {
      final created = PaymentRecord.fromJson(data['payment'] as Map<String, dynamic>);
      _myPayments = [created, ..._myPayments];
      notifyListeners();
      return created;
    }
    return null;
  }

  Future<void> loadMyGatePasses(String? token) async {
    if (token == null || token.isEmpty) return;
    try {
      final data = await _api.getJson('/gate-passes/mine', token: token);
      if (data['passes'] is List) {
        _myGatePasses = (data['passes'] as List)
            .map((e) => GatePass.fromJson(e as Map<String, dynamic>))
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<GatePass?> createGatePass({
    required String passType,
    required String visitorName,
    required String visitorPhone,
    required String vehicleNo,
    required String validDate,
    required String notes,
    required String? token,
  }) async {
    if (token == null || token.isEmpty) return null;
    final data = await _api.postJson(
      '/gate-passes',
      {
        'passType': passType,
        'visitorName': visitorName,
        'visitorPhone': visitorPhone,
        'vehicleNo': vehicleNo,
        'validDate': validDate,
        'notes': notes,
      },
      token: token,
    );
    if (data['pass'] is Map<String, dynamic>) {
      final created = GatePass.fromJson(data['pass'] as Map<String, dynamic>);
      _myGatePasses = [created, ..._myGatePasses];
      notifyListeners();
      return created;
    }
    return null;
  }

  Future<void> cancelGatePass(String id, String? token) async {
    if (token == null || token.isEmpty) return;
    try {
      final data = await _api.patchJson('/gate-passes/$id/cancel', {}, token: token);
      if (data['pass'] is Map<String, dynamic>) {
        final updated = GatePass.fromJson(data['pass'] as Map<String, dynamic>);
        _myGatePasses = _myGatePasses.map((g) => g.id == id ? updated : g).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> loadPropertyListings(String? token) async {
    try {
      final data = await _api.getJson('/listings', token: token);
      if (data['listings'] is List) {
        _propertyListings = (data['listings'] as List)
            .map((e) => PropertyListing.fromJson(e as Map<String, dynamic>))
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<PropertyListing?> createPropertyListing({
    required String listingType,
    required String propertyType,
    required String title,
    required String price,
    required String dimensions,
    required String description,
    required String contactPhone,
    String photoUrl = '',
    List<String> photos = const [],
    required String? token,
  }) async {
    if (token == null || token.isEmpty) return null;
    final allPhotos = <String>[
      ...photos.where((u) => u.trim().isNotEmpty),
      if (photoUrl.trim().isNotEmpty && !photos.contains(photoUrl.trim()))
        photoUrl.trim(),
    ];
    final data = await _api.postJson(
      '/listings',
      {
        'listingType': listingType,
        'propertyType': propertyType,
        'title': title,
        'price': price,
        'dimensions': dimensions,
        'description': description,
        'contactPhone': contactPhone,
        'photoUrl': allPhotos.isNotEmpty ? allPhotos.first : photoUrl,
        'photos': allPhotos,
      },
      token: token,
    );
    if (data['listing'] is Map<String, dynamic>) {
      final created = PropertyListing.fromJson(data['listing'] as Map<String, dynamic>);
      _propertyListings = [created, ..._propertyListings];
      notifyListeners();
      return created;
    }
    return null;
  }

  Future<void> markListingClosed(String id, String? token) async {
    if (token == null || token.isEmpty) return;
    try {
      final data = await _api.patchJson(
        '/listings/$id',
        {'status': 'Closed'},
        token: token,
      );
      if (data['listing'] is Map<String, dynamic>) {
        final updated = PropertyListing.fromJson(data['listing'] as Map<String, dynamic>);
        _propertyListings = _propertyListings.map((l) => l.id == id ? updated : l).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> deletePropertyListing(String id, String? token) async {
    if (token == null || token.isEmpty) return;
    try {
      await _api.deleteJson('/listings/$id', token: token);
      _propertyListings = _propertyListings.where((l) => l.id != id).toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadCommunityItems(String? token) async {
    try {
      final data = await _api.getJson('/items', token: token);
      if (data['items'] is List) {
        _communityItems = (data['items'] as List)
            .map((e) => CommunityItem.fromJson(e as Map<String, dynamic>))
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<CommunityItem?> createCommunityItem({
    required String category,
    required String condition,
    required String title,
    required String price,
    required String description,
    required String contactPhone,
    String photoUrl = '',
    List<String> photos = const [],
    required String? token,
  }) async {
    if (token == null || token.isEmpty) return null;
    final allPhotos = <String>[
      ...photos.where((u) => u.trim().isNotEmpty),
      if (photoUrl.trim().isNotEmpty && !photos.contains(photoUrl.trim()))
        photoUrl.trim(),
    ];
    final data = await _api.postJson(
      '/items',
      {
        'category': category,
        'condition': condition,
        'title': title,
        'price': price,
        'description': description,
        'contactPhone': contactPhone,
        'photoUrl': allPhotos.isNotEmpty ? allPhotos.first : photoUrl,
        'photos': allPhotos,
      },
      token: token,
    );
    if (data['item'] is Map<String, dynamic>) {
      final created = CommunityItem.fromJson(data['item'] as Map<String, dynamic>);
      _communityItems = [created, ..._communityItems];
      notifyListeners();
      return created;
    }
    return null;
  }

  Future<void> setCommunityItemStatus(String id, String status, String? token) async {
    if (token == null || token.isEmpty) return;
    try {
      final data = await _api.patchJson('/items/$id', {'status': status}, token: token);
      if (data['item'] is Map<String, dynamic>) {
        final updated = CommunityItem.fromJson(data['item'] as Map<String, dynamic>);
        _communityItems = _communityItems.map((it) => it.id == id ? updated : it).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> deleteCommunityItem(String id, String? token) async {
    if (token == null || token.isEmpty) return;
    try {
      await _api.deleteJson('/items/$id', token: token);
      _communityItems = _communityItems.where((it) => it.id != id).toList();
      notifyListeners();
    } catch (_) {}
  }

  // ==================== LOCAL HELP & JOBS ====================

  Future<void> loadLocalHelp(String? token) async {
    if (ApiService.disableNetwork) return;
    try {
      final results = await Future.wait([
        _api.getJson('/help-requests', token: token),
        _api.getJson('/local-helpers', token: token),
      ]);
      if (results[0]['helpRequests'] is List) {
        _helpRequests = (results[0]['helpRequests'] as List)
            .map((e) => HelpRequest.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (results[1]['localHelpers'] is List) {
        _localHelpers = (results[1]['localHelpers'] as List)
            .map((e) => LocalHelper.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<HelpRequest?> createHelpRequest({
    required String category,
    required String jobType,
    required String urgency,
    required String title,
    required String budget,
    required String description,
    required String contactPhone,
    required String? token,
    String localSiteNo = '',
    String localName = 'Resident',
    String localRole = 'owner',
  }) async {
    if (token != null && token.isNotEmpty && !ApiService.disableNetwork) {
      try {
        final data = await _api.postJson(
          '/help-requests',
          {
            'category': category,
            'jobType': jobType,
            'urgency': urgency,
            'title': title,
            'budget': budget,
            'description': description,
            'contactPhone': contactPhone,
          },
          token: token,
        );
        if (data['helpRequest'] is Map<String, dynamic>) {
          final created = HelpRequest.fromJson(data['helpRequest'] as Map<String, dynamic>);
          _helpRequests = [created, ..._helpRequests];
          notifyListeners();
          return created;
        }
      } catch (_) {}
    }

    // Offline fallback
    final created = HelpRequest(
      id: 'hlp-local-${DateTime.now().millisecondsSinceEpoch}',
      siteNo: localSiteNo.isNotEmpty ? localSiteNo : '7B-218',
      postedByName: localName,
      postedByRole: localRole,
      contactPhone: contactPhone,
      category: category,
      jobType: jobType,
      urgency: urgency,
      title: title,
      budget: budget,
      description: description,
      status: 'Open',
      ageDays: 0,
      daysRemaining: 15,
    );
    _helpRequests = [created, ..._helpRequests];
    notifyListeners();
    return created;
  }

  Future<bool> addHelpRecommendation({
    required String requestId,
    required String helperName,
    required String helperPhone,
    required String note,
    required String? token,
    String localSiteNo = '',
    String localName = 'Neighbor',
  }) async {
    if (token != null && token.isNotEmpty && !ApiService.disableNetwork) {
      try {
        final data = await _api.postJson(
          '/help-requests/$requestId/recommend',
          {
            'helperName': helperName,
            'helperPhone': helperPhone,
            'note': note,
          },
          token: token,
        );
        if (data['helpRequest'] is Map<String, dynamic>) {
          final updated = HelpRequest.fromJson(data['helpRequest'] as Map<String, dynamic>);
          _helpRequests = _helpRequests.map((h) => h.id == requestId ? updated : h).toList();
          notifyListeners();
          return true;
        }
      } catch (_) {}
    }

    final idx = _helpRequests.indexWhere((h) => h.id == requestId);
    if (idx == -1) return false;
    final rec = HelpRecommendation(
      id: 'rec-local-${DateTime.now().millisecondsSinceEpoch}',
      siteNo: localSiteNo.isNotEmpty ? localSiteNo : '7B-218',
      residentName: localName,
      helperName: helperName,
      helperPhone: helperPhone,
      note: note,
    );
    final updated = _helpRequests[idx].copyWith(
      recommendations: [rec, ..._helpRequests[idx].recommendations],
    );
    _helpRequests = _helpRequests.map((h) => h.id == requestId ? updated : h).toList();
    notifyListeners();
    return true;
  }

  Future<void> markHelpRequestStatus(String id, String status, String? token) async {
    if (token != null && token.isNotEmpty && !ApiService.disableNetwork) {
      try {
        final data = await _api.patchJson('/help-requests/$id', {'status': status}, token: token);
        if (data['helpRequest'] is Map<String, dynamic>) {
          final updated = HelpRequest.fromJson(data['helpRequest'] as Map<String, dynamic>);
          _helpRequests = _helpRequests.map((h) => h.id == id ? updated : h).toList();
          notifyListeners();
          return;
        }
      } catch (_) {}
    }
    _helpRequests = _helpRequests
        .map((h) => h.id == id ? h.copyWith(status: status) : h)
        .toList();
    notifyListeners();
  }

  Future<void> deleteHelpRequest(String id, String? token) async {
    if (token != null && token.isNotEmpty && !ApiService.disableNetwork) {
      try {
        await _api.deleteJson('/help-requests/$id', token: token);
      } catch (_) {}
    }
    _helpRequests = _helpRequests.where((h) => h.id != id).toList();
    notifyListeners();
  }

  Future<LocalHelper?> createLocalHelper({
    required String category,
    required String name,
    required String phone,
    required String availability,
    required String experience,
    required String area,
    required String notes,
    required String? token,
    String localSiteNo = '',
    String localName = 'Resident',
  }) async {
    if (token != null && token.isNotEmpty && !ApiService.disableNetwork) {
      try {
        final data = await _api.postJson(
          '/local-helpers',
          {
            'category': category,
            'name': name,
            'phone': phone,
            'availability': availability,
            'experience': experience,
            'area': area,
            'notes': notes,
          },
          token: token,
        );
        if (data['localHelper'] is Map<String, dynamic>) {
          final created = LocalHelper.fromJson(data['localHelper'] as Map<String, dynamic>);
          _localHelpers = [created, ..._localHelpers];
          notifyListeners();
          return created;
        }
      } catch (_) {}
    }

    final created = LocalHelper(
      id: 'lhp-local-${DateTime.now().millisecondsSinceEpoch}',
      category: category,
      name: name,
      phone: phone,
      availability: availability,
      experience: experience,
      area: area,
      notes: notes,
      addedBySiteNo: localSiteNo.isNotEmpty ? localSiteNo : '7B-218',
      addedByName: localName,
      vouchCount: 1,
      iVouched: true,
    );
    _localHelpers = [created, ..._localHelpers];
    notifyListeners();
    return created;
  }

  Future<void> toggleHelperVouch(String helperId, String? token) async {
    if (token != null && token.isNotEmpty && !ApiService.disableNetwork) {
      try {
        final data = await _api.postJson('/local-helpers/$helperId/vouch', {}, token: token);
        if (data['localHelper'] is Map<String, dynamic>) {
          final updated = LocalHelper.fromJson(data['localHelper'] as Map<String, dynamic>);
          _localHelpers = _localHelpers.map((h) => h.id == helperId ? updated : h).toList()
            ..sort((a, b) => b.vouchCount.compareTo(a.vouchCount));
          notifyListeners();
          return;
        }
      } catch (_) {}
    }

    _localHelpers = _localHelpers.map((h) {
      if (h.id != helperId) return h;
      final next = !h.iVouched;
      return h.copyWith(
        iVouched: next,
        vouchCount: (h.vouchCount + (next ? 1 : -1)).clamp(0, 9999),
      );
    }).toList()
      ..sort((a, b) => b.vouchCount.compareTo(a.vouchCount));
    notifyListeners();
  }

  Future<void> deleteLocalHelper(String id, String? token) async {
    if (token != null && token.isNotEmpty && !ApiService.disableNetwork) {
      try {
        await _api.deleteJson('/local-helpers/$id', token: token);
      } catch (_) {}
    }
    _localHelpers = _localHelpers.where((h) => h.id != id).toList();
    notifyListeners();
  }

  NoticeCategory _parseCategory(String raw) {
    switch (raw.toLowerCase()) {
      case 'meeting':
        return NoticeCategory.meeting;
      case 'maintenance':
        return NoticeCategory.maintenance;
      case 'roads':
        return NoticeCategory.roads;
      default:
        return NoticeCategory.general;
    }
  }
}
