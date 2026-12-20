import '../models/bda_update.dart';
import '../models/contact_person.dart';
import '../models/notice.dart';
import '../models/paid_entry.dart';

class LayoutMeta {
  static const String shortName = 'Arkavathi Connect';
  static const String associationName =
      'Arkavathi Layout Residents Association';
  static const String tagline = 'BDA Planned Layout · North Bengaluru';
  static const String locationShort = 'Arkavathi Layout, Bengaluru – 560064';
  static const String fullAddress =
      'Arkavathi Layout (BDA), Jakkur & Yelahanka Zone, Bengaluru, Karnataka 560064';
  static const String email = 'arkavathi.connect@gmail.com';
  static const String officeHours = 'Sat – Sun · 09:30 – 13:00 (Civic Park)';
  static const String aboutPrimary =
      'Arkavathi Connect brings together BDA site allottees and resident families '
      'across Arkavathi Layout to track BDA infrastructure, BBMP e-Khata & civic '
      'works, and neighborhood development transparently.';
  static const String aboutSecondary =
      'Stay updated with official BDA circulars, Cauvery & UGD progress, road '
      'asphalting, and collective civic representations in one light, clean app.';

  static const int maintenanceYear = 2026;
  static const int maintenanceAmount = 0;
  static const int totalPlots = 640;
  static const String layoutArea = 'BDA Layout · All Blocks';
  static const String upiId = '';
  static const String bankAccount = '';
  static const String bankName = '';
  static const String ifsc = '';
  static const String treasurerPhone = '9845007102';
  static const String waterSchedule = 'BWSSB Cauvery Stage V (Rollout Active)';
}

class MockData {
  static const List<BdaUpdate> bdaUpdates = [
    BdaUpdate(
      id: 'bda-1',
      circularNo: 'BDA/DS-4/ARK-7B/2026-142',
      title: 'BBMP e-Khata & A-Khata Transition Camp — Arkavathi 7th Block',
      category: 'e-Khata & BBMP',
      summary:
          'Weekend verification camp at Jakkur Ward 5 office for BDA allottees migrating from manual Khata to BBMP e-Aasthi e-Khata.',
      body:
          'All BDA allottees and subsequent purchasers in Arkavathi Layout 7th Block (Jakkur) can complete e-Khata verification at the special BBMP Ward 5 / BDA joint helpdesk.\n\n'
          'Documents to carry:\n'
          '• BDA Allotment Letter & Possession Certificate\n'
          '• Registered Absolute Sale Deed / Lease-cum-Sale Deed\n'
          '• Latest EC & BBMP Tax Paid Receipt\n'
          '• Owner Aadhaar, PAN copy & GPS plot photo\n\n'
          'Camp Schedule: Saturday & Sunday, 10:00 AM – 4:00 PM at Jakkur BBMP Ward Office.',
      issuedDate: '08 Dec 2026',
      sourceUrl: 'https://bbmpeaasthi.karnataka.gov.in/',
      priority: 'Important',
      status: 'Active',
    ),
    BdaUpdate(
      id: 'bda-2',
      circularNo: 'BWSSB/JAK-ARK/2026-54',
      title: 'Cauvery Stage V Feeder Line & UGD Connection Window Open',
      category: 'Cauvery & UGD',
      summary:
          'BWSSB North-East division has opened domestic Cauvery water & UGD sanitary connections for completed houses on 1st to 6th Main.',
      body:
          'Following pressure testing of the Jakkur feeder reservoir line, BWSSB has notified that owners with sanctioned building plans in Arkavathi 7th Block (1st to 6th Main) can apply online for Cauvery water and UGD connections.\n\n'
          'Applications are processed via the BWSSB citizen portal with licensed plumber endorsement and BDA/BBMP Khata copy.',
      issuedDate: '04 Dec 2026',
      sourceUrl: 'https://bwssb.karnataka.gov.in/',
      priority: 'Important',
      status: 'Active',
    ),
    BdaUpdate(
      id: 'bda-3',
      circularNo: 'BDA/ENG-N/2026-089',
      title: 'Asphalting & Storm-Water Drain Works on 4th–8th Main, Block 7',
      category: 'Infra & Roads',
      summary:
          'BDA Engineering Division (North) has awarded Stage-2 hot-mix asphalting and roadside shoulder drain slabs covering 2.4 km.',
      body:
          'Road surfacing and pre-cast SWD slab installation along 4th Main to 8th Main (towards Jakkur Aerodrome Road) starts 15 Dec 2026.\n\n'
          'Owners with active construction along these stretches are requested to keep sand, jelly, and debris inside plot boundaries.',
      issuedDate: '01 Dec 2026',
      sourceUrl: 'https://bdabangalore.org/',
      priority: 'Active',
      status: 'Active',
    ),
    BdaUpdate(
      id: 'bda-4',
      circularNo: 'BDA/ALOT/ARK/2026-311',
      title: 'BDA Possession Certificate & Sale Deed Verification Desk (North Div)',
      category: 'Allotment & Possession',
      summary:
          'Dedicated Tuesday & Thursday slot at BDA Head Office & RT Nagar Sub-Division for Arkavathi 7th Block clear-title site holders.',
      body:
          'Site owners awaiting pending Absolute Sale Deed execution after completing the 10-year lease period or needing corrected dimension endorsements can book an online slot via BDA e-Services.',
      issuedDate: '26 Nov 2026',
      sourceUrl: 'https://bdabangalore.org/',
      priority: 'Normal',
      status: 'Active',
    ),
    BdaUpdate(
      id: 'bda-5',
      circularNo: 'BDA/LEGAL/ARK/2026-19',
      title: 'REDO / Justice Keshavanarayana Committee — 7th Block Status Note',
      category: 'Legal & REDO',
      summary:
          'Updated survey-number verification list published for Jakkur & Sampigehalli villages under Arkavathi Layout 7th Block.',
      body:
          'BDA Legal Cell has published the consolidated status sheet distinguishing clear-title sites in 7th Block from survey numbers under alternate-site reallocation review.',
      issuedDate: '19 Nov 2026',
      sourceUrl: 'https://bdabangalore.org/',
      priority: 'Important',
      status: 'Active',
    ),
    BdaUpdate(
      id: 'bda-6',
      circularNo: 'BESCOM/YHK-S8/2026-77',
      title: 'Underground 11kV Cable & New 250kVA Transformer near Jakkur Main Rd',
      category: 'BESCOM & Civic',
      summary:
          'BESCOM Yelahanka S8 Sub-Division is upgrading voltage stability and commissioning a dedicated transformer serving Block 7 East.',
      body:
          'To support new residential connections and reduce summer voltage drops, BESCOM is replacing overhead conductors with underground 11kV cables near 2nd Cross and Jakkur Main Road.',
      issuedDate: '12 Nov 2026',
      sourceUrl: 'https://bescom.karnataka.gov.in/',
      priority: 'Normal',
      status: 'Active',
    ),
  ];

  static const List<ContactPerson> quickContacts = [
    ContactPerson(role: 'BDA North Division', name: 'RT Nagar / Hebbal Office', phone: '08023368435'),
    ContactPerson(role: 'BBMP Ward 5 (Jakkur)', name: 'Assistant Engineer & e-Khata', phone: '08022660000'),
    ContactPerson(role: 'BESCOM Jakkur S8', name: 'Power Outage & Meter Desk', phone: '1912'),
    ContactPerson(role: 'BWSSB Yelahanka', name: 'Cauvery Water & UGD Desk', phone: '1916'),
  ];

  static const List<ContactPerson> associationMembers = [
    ContactPerson(
      role: 'President',
      name: 'Venkatesh Murthy',
      phone: '9845007101',
      description: 'Leads BDA North Division & BBMP civic representations for Block 7.',
    ),
    ContactPerson(
      role: 'Secretary',
      name: 'Shruti Kulkarni',
      phone: '9845007102',
      description: 'Coordinates site owner registrations, circulars & e-Khata help camps.',
    ),
    ContactPerson(
      role: 'Infra Coordinator',
      name: 'Prashanth Gowda',
      phone: '9845007103',
      description: 'Tracks BDA road tarring, BWSSB Cauvery line, UGD & BESCOM works.',
    ),
    ContactPerson(
      role: 'Legal & BDA Liaison',
      name: 'Adv. Ramesh Babu',
      phone: '9845007104',
      description: 'Guides owners on BDA Sale Deed, Possession & e-Khata documentation.',
    ),
  ];

  static const List<ServiceContact> services = [
    ServiceContact(
      id: 'srv-1',
      title: 'e-Khata Document Consultant',
      detail: 'Srinivas (Jakkur) · e-Aasthi, EC & Tax Filing',
      phone: '9845221011',
    ),
    ServiceContact(
      id: 'srv-2',
      title: 'Licensed Plumber (BWSSB)',
      detail: 'Kumar Plumbing Works · Cauvery & UGD',
      phone: '9845221012',
    ),
    ServiceContact(
      id: 'srv-3',
      title: 'Electrician (BESCOM Panel)',
      detail: 'Ravi Electricals, Jakkur · Meter & Wiring',
      phone: '9845221013',
    ),
    ServiceContact(
      id: 'srv-4',
      title: 'Plot Clearing & Fencing',
      detail: 'Nagaraj Earthworks · Vacant Site Care',
      phone: '9845221014',
    ),
  ];

  static const List<ContactPerson> emergencyContacts = [
    ContactPerson(role: 'Sampigehalli Police', name: 'Arkavathi 7th Block Jurisdiction', phone: '112'),
    ContactPerson(role: 'Yelahanka Fire Station', name: 'Emergency Fire & Rescue', phone: '101'),
    ContactPerson(role: 'Aster CMI / Cytecare', name: 'Hebbal – Jakkur Ambulance', phone: '108'),
  ];

  static const List<Notice> notices = [
    Notice(
      id: 'n-1',
      title: 'Block 7 Owners Meet & BDA Liaison Review',
      summary:
          'Sunday 14 Dec at 10:00 AM near Jakkur 7th Block Civic Park — covering e-Khata camp, road asphalting, and Cauvery water follow-up.',
      body:
          'Dear Arkavathi Layout 7th Block site owners,\n\n'
          'We invite both resident families and non-resident plot owners to our quarterly review meet.\n\n'
          'Agenda:\n'
          '1. Status of BDA Stage-2 road asphalting & SWD work\n'
          '2. BBMP e-Khata & A-Khata transition support desk\n'
          '3. Cauvery Stage V & UGD connection tracking\n'
          '4. Cleanliness drive & vacant plot weed clearing',
      date: '14 Dec 2026',
      category: NoticeCategory.meeting,
      location: '7th Block Civic Park, Jakkur',
    ),
    Notice(
      id: 'n-2',
      title: 'Keep Construction Debris Off Roads Ahead of BDA Tarring',
      summary:
          'Owners with active house construction are requested to clear sand and jelly piles from road margins before 15 Dec.',
      body:
          'BDA Engineering Division will begin hot-mix road work on 4th to 8th Main next week. Please instruct contractors to store materials strictly inside plot boundaries.',
      date: '09 Dec 2026',
      category: NoticeCategory.roads,
      location: '4th – 8th Main, Block 7',
    ),
    Notice(
      id: 'n-3',
      title: 'BBMP Door-to-Door Dry & Wet Waste Collection Schedule',
      summary:
          'Auto-tipper timing updated to 7:30 AM – 9:30 AM daily for occupied houses across Block 7.',
      body:
          'BBMP Ward 5 Jakkur has deployed an additional Swachh auto-tipper for Arkavathi 7th Block. Please segregate wet and dry waste and avoid dumping in vacant plots.',
      date: '02 Dec 2026',
      category: NoticeCategory.maintenance,
      location: 'All Crosses, Block 7',
    ),
  ];

  static const List<PaidEntry> paidList = [
    PaidEntry(
      siteNo: '7B-218',
      ownerName: 'Raghavendra Rao',
      phone: '9845112201',
      isPaid: false,
      amount: 0,
      year: 2026,
      paidOn: 'Not applicable',
      paymentMode: 'N/A',
    ),
    PaidEntry(
      siteNo: '7B-104',
      ownerName: 'Nandini Deshpande',
      phone: '9845112202',
      isPaid: false,
      amount: 0,
      year: 2026,
      paidOn: 'Not applicable',
      paymentMode: 'N/A',
    ),
  ];

  static const List<String> rules = [
    'Follow BBMP sanctioned building plan & mandatory setback norms for 20×30, 30×40, and 40×60 BDA sites.',
    'Do not dump construction debris, earth, or household waste on neighboring vacant BDA plots or road margins.',
    'Install mandatory rainwater harvesting (RWH) pits for all newly built houses as per BWSSB regulations.',
    'Keep vacant sites cleared of wild shrubs and weeds before monsoon to prevent snake & mosquito hazards.',
    'Obtain BESCOM temporary power connection legally during construction — avoid tapping streetlight poles.',
    'Update BBMP e-Khata and pay annual property tax on time via BBMP e-Aasthi to keep site records clean.',
  ];
}
