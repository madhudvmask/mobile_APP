import 'package:flutter/foundation.dart';

class LocaleProvider extends ChangeNotifier {
  bool _isKannada = false;

  bool get isKannada => _isKannada;
  String get code => _isKannada ? 'kn' : 'en';

  void toggle() {
    _isKannada = !_isKannada;
    notifyListeners();
  }

  void setKannada(bool value) {
    if (_isKannada == value) return;
    _isKannada = value;
    notifyListeners();
  }

  String t(String key) => AppStrings.tr(key, _isKannada);
}

class AppStrings {
  static const Map<String, Map<String, String>> _strings = {
    'home': {'en': 'Home', 'kn': 'ಮುಖಪುಟ'},
    'notices': {'en': 'Notices', 'kn': 'ಸೂಚನೆಗಳು'},
    'notifications': {'en': 'Notifications & Alerts', 'kn': 'ಅಧಿಸೂಚನೆಗಳು'},
    'pay': {'en': 'Pay', 'kn': 'ಪಾವತಿ'},
    'more': {'en': 'More', 'kn': 'ಇನ್ನಷ್ಟು'},
    'hi': {'en': 'Hi', 'kn': 'ನಮಸ್ಕಾರ'},
    'site': {'en': 'Site', 'kn': 'ಸೈಟ್'},
    'pay_now': {'en': 'Pay now', 'kn': 'ಈಗ ಪಾವತಿಸಿ'},
    'paid': {'en': 'Paid', 'kn': 'ಪಾವತಿಸಲಾಗಿದೆ'},
    'due': {'en': 'Due', 'kn': 'ಬಾಕಿ ಇದೆ'},
    'numbers': {'en': 'Numbers', 'kn': 'ಸಂಪರ್ಕ'},
    'complaint': {'en': 'Complaint', 'kn': 'ದೂರು'},
    'latest_notice': {'en': 'Latest notice', 'kn': 'ಇತ್ತೀಚಿನ ಸೂಚನೆ'},
    'view_all': {'en': 'View all', 'kn': 'ಎಲ್ಲವನ್ನೂ ನೋಡಿ'},
    'association': {'en': 'Association', 'kn': 'ಸಂಘದ ವಿವರ'},
    'helpful_numbers': {'en': 'Helpful numbers', 'kn': 'ಉಪಯುಕ್ತ ಸಂಖ್ಯೆಗಳು'},
    'paid_list': {'en': 'Paid list', 'kn': 'ಪಾವತಿ ಪಟ್ಟಿ'},
    'register_complaint': {'en': 'Register complaint', 'kn': 'ದೂರು ದಾಖಲಿಸಿ'},
    'my_complaints': {'en': 'My complaints', 'kn': 'ನನ್ನ ದೂರುಗಳು'},
    'accounts_docs': {'en': 'Accounts & Documents', 'kn': 'ಲೆಕ್ಕಪತ್ರ ಮತ್ತು ದಾಖಲೆಗಳು'},
    'polls_events': {'en': 'Polls & Events', 'kn': 'ಮತದಾನ ಮತ್ತು ಕಾರ್ಯಕ್ರಮಗಳು'},
    'gate_pass': {'en': 'Gate & Visitor pass', 'kn': 'ಗೇಟ್ ಮತ್ತು ಸಂದರ್ಶಕರ ಪಾಸ್'},
    'rules': {'en': 'Rules', 'kn': 'ನಿಯಮಗಳು'},
    'layout_map': {'en': 'Layout map', 'kn': 'ಲೇಔಟ್ ನಕ್ಷೆ'},
    'my_profile': {'en': 'My profile', 'kn': 'ನನ್ನ ಪ್ರೊಫೈಲ್'},
    'my_tenants': {'en': 'My Tenants', 'kn': 'ನನ್ನ ಬಾಡಿಗೆದಾರರು'},
    'about_layout': {'en': 'About Arkavathi Layout', 'kn': 'ಅರ್ಕಾವತಿ ಲೇಔಟ್ ಬಗ್ಗೆ'},
    'logout': {'en': 'Logout', 'kn': 'ಲಾಗ್ ಔಟ್'},
    'language': {'en': 'Language', 'kn': 'ಭಾಷೆ'},
    'english': {'en': 'English', 'kn': 'ಇಂಗ್ಲಿಷ್'},
    'kannada': {'en': 'ಕನ್ನಡ', 'kn': 'ಕನ್ನಡ'},
    'pay_maintenance': {'en': 'Pay maintenance', 'kn': 'ನಿರ್ವಹಣೆ ಪಾವತಿ'},
    'upload_proof': {'en': 'Submit payment proof / UTR', 'kn': 'ಪಾವತಿ ಪುರಾವೆ / UTR ಸಲ್ಲಿಸಿ'},
    'download_receipt': {'en': 'Download Official PDF Receipt', 'kn': 'ಅಧಿಕೃತ PDF ರಸೀದಿ ಡೌನ್‌ಲೋಡ್'},
    'accounts': {'en': 'Accounts', 'kn': 'ಲೆಕ್ಕಪತ್ರ'},
    'documents': {'en': 'Documents', 'kn': 'ದಾಖಲೆಗಳು'},
    'polls': {'en': 'Polls', 'kn': 'ಮತದಾನ'},
    'events': {'en': 'Events & Gallery', 'kn': 'ಕಾರ್ಯಕ್ರಮಗಳು'},
    'total_income': {'en': 'Total Income', 'kn': 'ಒಟ್ಟು ಆದಾಯ'},
    'total_expense': {'en': 'Total Expense', 'kn': 'ಒಟ್ಟು ವೆಚ್ಚ'},
    'net_balance': {'en': 'Net Balance', 'kn': 'ಉಳಿದ ಮೊತ್ತ'},
    'create_pass': {'en': 'Create Gate Pass', 'kn': 'ಹೊಸ ಗೇಟ್ ಪಾಸ್'},
    'plot_status': {'en': 'Plot status', 'kn': 'ಸೈಟ್ ಸ್ಥಿತಿ'},
    'rent_sell': {'en': 'Rent & Sell Board', 'kn': 'ಬಾಡಿಗೆ ಮತ್ತು ಮಾರಾಟ'},
    'post_property': {'en': 'Post Property', 'kn': 'ಜಾಹೀರಾತು ಪೋಸ್ಟ್ ಮಾಡಿ'},
    'for_rent': {'en': 'For Rent', 'kn': 'ಬಾಡಿಗೆಗೆ'},
    'for_sale': {'en': 'For Sale', 'kn': 'ಮಾರಾಟಕ್ಕೆ'},
    'my_posts': {'en': 'My Posts', 'kn': 'ನನ್ನ ಪೋಸ್ಟ್‌ಗಳು'},
    'buy_sell': {'en': 'Community Buy & Sell', 'kn': 'ಸಮುದಾಯ ಖರೀದಿ ಮತ್ತು ಮಾರಾಟ'},
    'local_help': {'en': 'Local Help & Jobs', 'kn': 'ಸ್ಥಳೀಯ ಸಹಾಯ ಮತ್ತು ಉದ್ಯೋಗ'},
    'local_help_short': {'en': 'Help & Jobs', 'kn': 'ಸಹಾಯ / ಉದ್ಯೋಗ'},
    'post_item': {'en': 'Post Item', 'kn': 'ವಸ್ತು ಪೋಸ್ಟ್ ಮಾಡಿ'},
    'quick_services': {'en': 'Layout services', 'kn': 'ಲೇಔಟ್ ಸೇವೆಗಳು'},
    'community_boards': {'en': 'Community marketplace', 'kn': 'ಸಮುದಾಯ ಮಾರುಕಟ್ಟೆ'},
    'gate_pass_short': {'en': 'Gate Pass', 'kn': 'ಗೇಟ್ ಪಾಸ್'},
    'accounts_short': {'en': 'Accounts', 'kn': 'ಲೆಕ್ಕಪತ್ರ'},
    'polls_short': {'en': 'Polls', 'kn': 'ಮತದಾನ'},
    'rent_sell_short': {'en': 'Rent & Sell', 'kn': 'ಬಾಡಿಗೆ / ಮಾರಾಟ'},
    'buy_sell_short': {'en': 'Buy & Sell', 'kn': 'ಖರೀದಿ / ಮಾರಾಟ'},
    'admin_approval_required': {
      'en': 'Admin approval required',
      'kn': 'ಆಡ್ಮಿನ್ ಅನುಮೋದನೆ ಅಗತ್ಯವಿದೆ',
    },
    'pending_approval_note': {
      'en': 'To log in, an Association Admin needs to approve your registration.',
      'kn': 'ಲಾಗಿನ್ ಆಗಲು ಸಂಘದ ಆಡ್ಮಿನ್ ನಿಮ್ಮ ನೋಂದಣಿಯನ್ನು ಅನುಮೋದಿಸಬೇಕು.',
    },
    'terms_privacy': {
      'en': 'Terms & Privacy',
      'kn': 'ನಿಯಮಗಳು ಮತ್ತು ಗೌಪ್ಯತೆ',
    },
    'live_poll': {
      'en': 'Live community poll',
      'kn': 'ಸಮುದಾಯ ಮತದಾನ',
    },
    'all_polls': {
      'en': 'All polls',
      'kn': 'ಎಲ್ಲಾ ಮತದಾನಗಳು',
    },
    'bda_updates': {
      'en': 'BDA Updates',
      'kn': 'ಬಿಡಿಎ ಅಪ್‌ಡೇಟ್‌ಗಳು',
    },
    'bda_short': {
      'en': 'BDA Alerts',
      'kn': 'ಬಿಡಿಎ ಸೂಚನೆ',
    },
    'civic_issues': {
      'en': 'Civic Issues',
      'kn': 'ನಾಗರಿಕ ದೂರು',
    },
    'civic_guidelines': {
      'en': 'BDA & Civic Guidelines',
      'kn': 'ಬಿಡಿಎ ಮತ್ತು ನಾಗರಿಕ ನಿಯಮಗಳು',
    },
    'docs_guides': {
      'en': 'BDA Docs & Funds',
      'kn': 'ಬಿಡಿಎ ದಾಖಲೆಗಳು',
    },
    'docs_short': {
      'en': 'BDA Docs',
      'kn': 'ಬಿಡಿಎ ದಾಖಲೆ',
    },
    'block_map': {
      'en': 'Layout Map',
      'kn': 'ಲೇಔಟ್ ನಕ್ಷೆ',
    },
    'latest_bda': {
      'en': 'Latest BDA circular',
      'kn': 'ಇತ್ತೀಚಿನ ಬಿಡಿಎ ಸುತ್ತೋಲೆ',
    },
  };

  static String tr(String key, bool isKannada) {
    final entry = _strings[key];
    if (entry == null) return key;
    return isKannada ? (entry['kn'] ?? entry['en'] ?? key) : (entry['en'] ?? key);
  }
}
