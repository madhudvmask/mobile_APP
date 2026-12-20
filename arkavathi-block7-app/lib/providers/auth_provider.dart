import 'package:flutter/foundation.dart';
import '../data/mock_data.dart';
import '../models/resident.dart';
import '../models/tenant_record.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  Resident? _resident;
  String? _token;
  bool _isOnlineSession = false;
  List<TenantRecord> _myTenants = [];
  bool _loadingTenants = false;

  Resident? get resident => _resident;
  String? get token => _token;
  bool get isLoggedIn => _resident != null;
  bool get isOnlineSession => _isOnlineSession;
  bool get isOwner => _resident?.isOwner ?? true;
  bool get isTenant => _resident?.isTenant ?? false;

  List<TenantRecord> get myTenants => List.unmodifiable(_myTenants);
  bool get loadingTenants => _loadingTenants;
  int get pendingTenantCount => _myTenants.where((t) => t.isPending).length;
  int get activeTenantCount => _myTenants.where((t) => t.isApproved).length;

  /// Calls Node + SQLite backend (/api/auth/login).
  /// Accepts Site No (Owner) or 10-digit Mobile No (Tenant).
  /// Throws ApiException on wrong password / pending / vacated;
  /// falls back locally if backend is unreachable.
  Future<void> signIn({
    required String siteNo,
    required String password,
  }) async {
    final trimmed = siteNo.trim();
    final normalized = trimmed.toUpperCase();
    try {
      final data = await _api.postJson('/auth/login', {
        'siteNo': trimmed,
        'password': password,
      });
      _token = data['token'] as String?;
      _isOnlineSession = true;
      _resident = _residentFromJson(data['resident'] as Map<String, dynamic>);
      _myTenants = [];
      notifyListeners();
      if (_resident!.isOwner) {
        loadMyTenants();
      }
      return;
    } on ApiException {
      rethrow;
    } catch (_) {
      // Never allow offline mock authentication bypass in Play Store release builds
      if (kReleaseMode) {
        throw ApiException(
          'Unable to reach the server. Please check your internet connection and try again.',
        );
      }
      // Offline fallback so local preview and widget tests still work smoothly
      _token = null;
      _isOnlineSession = false;
      final digits = trimmed.replaceAll(RegExp(r'\D'), '');
      final isPhoneLike = digits.length >= 10 && RegExp(r'^[0-9+\-\s]+$').hasMatch(trimmed);

      if (isPhoneLike) {
        final phoneKey = digits.length > 10 ? digits.substring(digits.length - 10) : digits;
        if (phoneKey == '9880112244') {
          _resident = const Resident(
            role: 'tenant',
            tenantId: 'tnt-2',
            name: 'Priya Nair',
            siteNo: '7B-218',
            ownerName: 'Raghavendra Rao',
            floorUnit: 'Ground Floor · Annexe',
            phone: '9880112244',
            isMaintenancePaid: false,
            plotStatus: 'Tenant · Ground Floor · Annexe',
            validUntil: '15 Oct 2027',
            approvedBy: 'Owner',
            email: 'priya.nair@gmail.com',
            vehicleNo: 'KA-04-MN-8821',
            familyMembers: '2',
            currentAddress: 'Ground Floor · Annexe, Site 7B-218, Arkavathi 7th Block, Jakkur',
          );
        } else {
          _resident = Resident(
            role: 'tenant',
            tenantId: 'tnt-1',
            name: 'Arun Prakash',
            siteNo: '7B-402',
            ownerName: 'Deepak Kulkarni',
            floorUnit: '1st Floor',
            phone: phoneKey,
            isMaintenancePaid: false,
            plotStatus: 'Tenant · 1st Floor',
            validUntil: '10 Nov 2027',
            approvedBy: 'Owner',
            email: 'arun.prakash@gmail.com',
            vehicleNo: 'KA-50-EC-4410',
            familyMembers: '3',
            currentAddress: '1st Floor, Site 7B-402, Arkavathi 7th Block, Jakkur',
          );
        }
        _myTenants = [];
        notifyListeners();
        return;
      }

      final match = MockData.paidList.where(
        (e) => e.siteNo.toUpperCase() == normalized,
      );
      if (match.isNotEmpty) {
        final entry = match.first;
        _resident = Resident(
          role: 'owner',
          name: entry.ownerName,
          ownerName: entry.ownerName,
          siteNo: entry.siteNo,
          phone: entry.phone,
          isMaintenancePaid: entry.isPaid,
          plotStatus: 'House Built · Owner',
          plotDimension: '30 × 40 ft (1,200 sq.ft)',
          currentAddress: 'Arkavathi Layout 7th Block, Jakkur, Bengaluru 560064',
        );
      } else {
        _resident = Resident(
          role: 'owner',
          name: 'Raghavendra Rao',
          ownerName: 'Raghavendra Rao',
          siteNo: normalized.isEmpty ? '7B-218' : normalized,
          phone: '9845112201',
          isMaintenancePaid: false,
          plotStatus: 'House Built · Owner',
          plotDimension: '30 × 40 ft (1,200 sq.ft)',
          currentAddress: 'Arkavathi Layout 7th Block, Jakkur, Bengaluru 560064',
        );
      }
      _myTenants = _offlineDemoTenantsFor(_resident!.siteNo);
      notifyListeners();
    }
  }

  /// Submits a new Plot Owner or Rental Tenant registration request.
  /// Does NOT log the user in — Owner/Admin must approve before signIn succeeds.
  Future<String> register({
    String accountType = 'owner',
    required String name,
    required String siteNo,
    required String phone,
    required String password,
    String floorUnit = '',
    String ownerName = '',
    String alternatePhone = '',
    String email = '',
    String plotStatus = 'House Built · Owner',
    String plotDimension = '',
    String currentAddress = '',
    String vehicleNo = '',
    String familyMembers = '',
    String? photoDataUrl,
  }) async {
    final normalized = siteNo.trim().toUpperCase();
    final isTenantReg = accountType.toLowerCase() == 'tenant';
    try {
      final data = await _api.postJson('/auth/register', {
        'accountType': isTenantReg ? 'tenant' : 'owner',
        'name': name.trim(),
        'siteNo': normalized,
        'phone': phone.trim(),
        'floorUnit': floorUnit.trim(),
        'ownerName': ownerName.trim(),
        'alternatePhone': alternatePhone.trim(),
        'email': email.trim(),
        'password': password,
        'plotStatus': plotStatus.trim(),
        'plotDimension': plotDimension.trim(),
        'currentAddress': currentAddress.trim(),
        'vehicleNo': vehicleNo.trim().toUpperCase(),
        'familyMembers': familyMembers.trim(),
        if (photoDataUrl != null && photoDataUrl.isNotEmpty)
          'photoDataUrl': photoDataUrl,
      });
      _token = null;
      _resident = null;
      _isOnlineSession = false;
      _myTenants = [];
      notifyListeners();
      return (data['message'] as String?) ??
          (isTenantReg
              ? 'Tenant registration submitted for Site $normalized! The Plot Owner or Admin needs to approve before you can sign in.'
              : 'Registration submitted! To log in, an Association Admin needs to approve your account first.');
    } on ApiException {
      rethrow;
    } catch (_) {
      _token = null;
      _resident = null;
      _isOnlineSession = false;
      _myTenants = [];
      notifyListeners();
      return isTenantReg
          ? 'Tenant registration submitted for Site $normalized ($floorUnit)! Once the Plot Owner or Admin approves, sign in using your mobile number.'
          : 'Registration submitted for Site $normalized! To log in, an Association Admin needs to approve your account first.';
    }
  }

  Future<void> refreshProfile() async {
    if (_token == null) return;
    try {
      final data = await _api.getJson('/auth/me', token: _token);
      _resident = _residentFromJson(data['resident'] as Map<String, dynamic>);
      notifyListeners();
    } catch (_) {
      // Ignore refresh failure when offline
    }
  }

  Future<bool> updateProfile({
    String? name,
    String? phone,
    String? alternatePhone,
    String? email,
    String? photoUrl,
    String? plotStatus,
    String? plotDimension,
    String? currentAddress,
    String? familyMembers,
    String? vehicleNo,
    String? floorUnit,
  }) async {
    if (_resident == null) return false;
    _resident = _resident!.copyWith(
      name: name,
      phone: phone,
      alternatePhone: alternatePhone,
      email: email,
      photoUrl: photoUrl,
      plotStatus: plotStatus,
      plotDimension: plotDimension,
      currentAddress: currentAddress,
      familyMembers: familyMembers,
      vehicleNo: vehicleNo,
      floorUnit: floorUnit,
    );
    notifyListeners();

    if (_token == null || _token!.isEmpty) return false;
    try {
      final data = await _api.patchJson(
        '/auth/me',
        {
          'name': ?name,
          'phone': ?phone,
          'alternatePhone': ?alternatePhone,
          'email': ?email,
          'photoUrl': ?photoUrl,
          'plotStatus': ?plotStatus,
          'plotDimension': ?plotDimension,
          'currentAddress': ?currentAddress,
          'familyMembers': ?familyMembers,
          'vehicleNo': ?vehicleNo,
          'floorUnit': ?floorUnit,
        },
        token: _token,
      );
      _resident = _residentFromJson(data['resident'] as Map<String, dynamic>);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ==================== OWNER TENANT MANAGEMENT ====================

  Future<void> loadMyTenants() async {
    if (_resident == null || !_resident!.isOwner) {
      _myTenants = [];
      notifyListeners();
      return;
    }
    _loadingTenants = true;
    notifyListeners();
    try {
      if (_token != null && _token!.isNotEmpty) {
        final data = await _api.getJson('/owner/tenants', token: _token);
        final list = (data['tenants'] as List<dynamic>? ?? [])
            .map((e) => TenantRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        _myTenants = list;
      } else if (_myTenants.isEmpty) {
        _myTenants = _offlineDemoTenantsFor(_resident!.siteNo);
      }
    } catch (_) {
      if (_myTenants.isEmpty) {
        _myTenants = _offlineDemoTenantsFor(_resident!.siteNo);
      }
    } finally {
      _loadingTenants = false;
      notifyListeners();
    }
  }

  Future<TenantRecord?> addTenant({
    required String name,
    required String phone,
    required String floorUnit,
    String email = '',
    String vehicleNo = '',
    String familyMembers = '',
    String password = '',
  }) async {
    if (_resident == null || !_resident!.isOwner) return null;
    if (_token != null && _token!.isNotEmpty) {
      final data = await _api.postJson(
        '/owner/tenants',
        {
          'name': name.trim(),
          'phone': phone.trim(),
          'floorUnit': floorUnit.trim(),
          'email': email.trim(),
          'vehicleNo': vehicleNo.trim().toUpperCase(),
          'familyMembers': familyMembers.trim(),
          if (password.trim().isNotEmpty) 'password': password.trim(),
        },
        token: _token,
      );
      final created = TenantRecord.fromJson(data['tenant'] as Map<String, dynamic>);
      _myTenants = [created, ..._myTenants.where((t) => t.id != created.id)];
      notifyListeners();
      return created;
    }

    // Offline fallback
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final phoneKey = digits.length > 10 ? digits.substring(digits.length - 10) : digits;
    final created = TenantRecord(
      id: 'tnt-local-${DateTime.now().millisecondsSinceEpoch}',
      siteNo: _resident!.siteNo,
      ownerName: _resident!.name,
      floorUnit: floorUnit.trim(),
      name: name.trim(),
      phone: phoneKey,
      email: email.trim(),
      vehicleNo: vehicleNo.trim().toUpperCase(),
      familyMembers: familyMembers.trim(),
      approvalStatus: 'Approved',
      approvedBy: 'Owner',
      validUntil: '10 Nov 2027',
    );
    _myTenants = [created, ..._myTenants];
    notifyListeners();
    return created;
  }

  Future<bool> updateTenantStatus({
    required String tenantId,
    String? approvalStatus,
    bool renew = false,
  }) async {
    if (_resident == null || !_resident!.isOwner) return false;
    try {
      if (_token != null && _token!.isNotEmpty) {
        final data = await _api.patchJson(
          '/owner/tenants/$tenantId',
          {
            'approvalStatus': ?approvalStatus,
            if (renew) 'renew': true,
          },
          token: _token,
        );
        final updated = TenantRecord.fromJson(data['tenant'] as Map<String, dynamic>);
        _myTenants = _myTenants
            .map((t) => t.id == tenantId ? updated : t)
            .toList();
        notifyListeners();
        return true;
      }

      // Offline fallback
      _myTenants = _myTenants.map((t) {
        if (t.id != tenantId) return t;
        return t.copyWith(
          approvalStatus: renew ? 'Approved' : (approvalStatus ?? t.approvalStatus),
          approvedBy: (renew || approvalStatus == 'Approved') ? 'Owner' : t.approvedBy,
          validUntil: renew ? '10 Nov 2027' : t.validUntil,
        );
      }).toList();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> uploadPhotoBytes({
    required Uint8List bytes,
    required String filename,
    String prefix = 'resident',
  }) async {
    if (_token == null || _token!.isEmpty) return null;
    try {
      return await _api.uploadImage(
        bytes: bytes,
        filename: filename,
        prefix: prefix,
        token: _token!,
      );
    } catch (_) {
      return null;
    }
  }

  void signOut() {
    _resident = null;
    _token = null;
    _isOnlineSession = false;
    _myTenants = [];
    notifyListeners();
  }

  /// Permanently deletes the signed-in resident/tenant account (Google Play Store requirement).
  Future<void> deleteAccount({required String password}) async {
    if (_token != null && _token!.isNotEmpty) {
      await _api.deleteJson(
        '/auth/me',
        body: {'password': password},
        token: _token,
      );
    } else if (kReleaseMode) {
      throw ApiException('Please sign in while online to delete your account.');
    }
    signOut();
  }

  List<TenantRecord> _offlineDemoTenantsFor(String siteNo) {
    final up = siteNo.toUpperCase();
    if (up == '7B-218') {
      return const [
        TenantRecord(
          id: 'tnt-3',
          siteNo: '7B-218',
          ownerName: 'Raghavendra Rao',
          floorUnit: '2nd Floor · Unit 2B',
          name: 'Vikram Shetty',
          phone: '9880112255',
          email: 'vikram.shetty@gmail.com',
          vehicleNo: 'KA-01-HT-3092',
          familyMembers: '3',
          approvalStatus: 'Pending',
          validUntil: '10 Nov 2027',
        ),
        TenantRecord(
          id: 'tnt-2',
          siteNo: '7B-218',
          ownerName: 'Raghavendra Rao',
          floorUnit: 'Ground Floor · Annexe',
          name: 'Priya Nair',
          phone: '9880112244',
          email: 'priya.nair@gmail.com',
          vehicleNo: 'KA-04-MN-8821',
          familyMembers: '2',
          approvalStatus: 'Approved',
          approvedBy: 'Owner',
          validUntil: '15 Oct 2027',
        ),
      ];
    }
    if (up == '7B-402') {
      return const [
        TenantRecord(
          id: 'tnt-1',
          siteNo: '7B-402',
          ownerName: 'Deepak Kulkarni',
          floorUnit: '1st Floor',
          name: 'Arun Prakash',
          phone: '9880112233',
          email: 'arun.prakash@gmail.com',
          vehicleNo: 'KA-50-EC-4410',
          familyMembers: '3',
          approvalStatus: 'Approved',
          approvedBy: 'Owner',
          validUntil: '10 Nov 2027',
        ),
      ];
    }
    return const [];
  }

  Resident _residentFromJson(Map<String, dynamic> json) {
    return Resident(
      role: (json['role'] ?? 'owner').toString(),
      tenantId: (json['tenantId'] ?? json['id'] ?? '').toString(),
      floorUnit: (json['floorUnit'] ?? '').toString(),
      validUntil: (json['validUntil'] ?? '').toString(),
      ownerName: (json['ownerName'] ?? '').toString(),
      approvedBy: (json['approvedBy'] ?? '').toString(),
      name: (json['name'] ?? 'Resident').toString(),
      siteNo: (json['siteNo'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      isMaintenancePaid: json['isPaid'] == true,
      photoUrl: (json['photoUrl'] ?? '').toString(),
      plotStatus: (json['plotStatus'] ?? 'House Built · Owner').toString(),
      email: (json['email'] ?? '').toString(),
      alternatePhone: (json['alternatePhone'] ?? '').toString(),
      plotDimension: (json['plotDimension'] ?? '').toString(),
      currentAddress: (json['currentAddress'] ?? '').toString(),
      vehicleNo: (json['vehicleNo'] ?? '').toString(),
      familyMembers: (json['familyMembers'] ?? '').toString(),
      ownershipProofUrl: (json['ownershipProofUrl'] ?? '').toString(),
      approvalStatus: (json['approvalStatus'] ?? 'Approved').toString(),
    );
  }
}
