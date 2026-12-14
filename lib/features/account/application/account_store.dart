import '../../campus/campus_point.dart';

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/account_documents.dart';
import '../domain/account_profile.dart';
import '../domain/account_profile_repository.dart';

class DemoAppointment {
  DemoAppointment({
    required this.id,
    required this.title,
    required this.price,
    required this.image,
    required this.seller,
    required this.location,
    required this.when,
    required this.payment,
    required this.mode,
    this.status = 'scheduled',
    this.sellerUid = '',
    this.listing = '',
  });
  final String id, title, price, image, seller, location, when, payment, mode;
  final String sellerUid, listing;
  String status;
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'price': price,
    'image': image,
    'seller': seller,
    'location': location,
    if (CampusPoint.named(location) case final p?) 'campusPoint': p.data,
    'when': when,
    'payment': payment,
    'mode': mode,
    'status': status,
    if (sellerUid.isNotEmpty) 'sellerUid': sellerUid,
    if (listing.isNotEmpty) 'listing': listing,
  };
  factory DemoAppointment.fromJson(Map<String, dynamic> j) => DemoAppointment(
    id: j['id'],
    title: j['title'],
    price: j['price'],
    image: j['image'],
    seller: j['seller'],
    location: j['location'],
    when: j['when'],
    payment: j['payment'],
    mode: j['mode'],
    status: j['status'],
    sellerUid: j['sellerUid'] ?? '',
    listing: j['listing'] ?? '',
  );
  String get statusLabel => switch (status) {
    'completed' => 'Đã hoàn tất',
    'cancelled' => 'Đã hủy',
    _ => 'Đã đặt lịch',
  };
}

class AccountStore extends ChangeNotifier {
  static final instance = AccountStore();
  SharedPreferences? _prefs;
  String _key = 'demo-ui';
  String? _uid;
  String? get uid => _uid;
  String? get cloudUid => _profileRepository == null ? null : _uid;
  AccountProfileRepository? _profileRepository;
  Object? _profileSyncError;
  AccountDocuments? _documents;
  Future<bool> Function(AccountProfile)? _ensurePublic;
  bool _appointmentSyncPending = false;
  bool _syncingAppointments = false;
  String? _uploadedAvatarPath;
  String? _uploadedAvatarUrl;
  String? email;
  bool studentVerified = false;
  String name = 'Sinh viên ReLoop', university = '', dorm = '', bio = '';
  bool messages = true,
      reminders = true,
      news = false,
      readNotifications = false;
  String avatarPath = '';
  final Map<String, bool> privacy = {};
  final List<Map<String, String>> supportRequests = [];
  final Map<String, bool> extraNotifications = {};
  bool verificationRequested = false;
  final List<DemoAppointment> appointments = [];
  bool get hasProfileSyncError => _profileSyncError != null;
  bool get isGuest => email == null || email!.isEmpty;
  bool get showName => privacy['name'] ?? true;
  bool get showSchool => privacy['school'] ?? false;
  bool get showAvatar => privacy['avatar'] ?? true;
  PublicAccountProfile get publicProfile =>
      _profileSnapshot().publicProfile(studentVerified: studentVerified);

  void setEmail(String? value) {
    email = value;
    notifyListeners();
  }

  void clearSession() {
    _prefs = null;
    _uid = null;
    _profileRepository = null;
    _documents = null;
    _ensurePublic = null;
    _profileSyncError = null;
    _appointmentSyncPending = false;
    _syncingAppointments = false;
    _uploadedAvatarPath = _uploadedAvatarUrl = null;
    email = null;
    studentVerified = false;
    name = 'Sinh viên ReLoop';
    university = dorm = bio = avatarPath = '';
    privacy.clear();
    appointments.clear();
    supportRequests.clear();
    extraNotifications.clear();
    verificationRequested = false;
    messages = reminders = true;
    news = readNotifications = false;
    notifyListeners();
  }

  Future<void> load(
    String uid, {
    AccountProfileRepository? profileRepository,
    AccountDocuments? documents,
    String? email,
    Future<bool> Function(AccountProfile)? ensurePublic,
  }) async {
    _prefs = await SharedPreferences.getInstance();
    _key = 'demo-ui-$uid';
    _uid = uid;
    this.email = email == null || email.isEmpty ? null : email;
    studentVerified = false;
    _documents = documents;
    _uploadedAvatarPath = _uploadedAvatarUrl = null;
    _ensurePublic = ensurePublic;
    _profileRepository = profileRepository;
    _profileSyncError = null;
    final raw = _prefs!.getString(_key);
    final j = raw == null
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    name = j['name'] ?? 'Sinh viên ReLoop';
    university = j['university'] ?? '';
    dorm = j['dorm'] ?? '';
    bio = j['bio'] ?? '';
    avatarPath = j['avatarPath'] ?? '';
    privacy
      ..clear()
      ..addAll(Map<String, bool>.from(j['privacy'] ?? {}));
    supportRequests
      ..clear()
      ..addAll(
        (j['supportRequests'] as List? ?? []).map(
          (v) => Map<String, String>.from(v),
        ),
      );
    extraNotifications
      ..clear()
      ..addAll(Map<String, bool>.from(j['extraNotifications'] ?? {}));
    messages = j['messages'] ?? true;
    reminders = j['reminders'] ?? true;
    news = j['news'] ?? false;
    readNotifications = j['readNotifications'] ?? false;
    verificationRequested = j['verificationRequested'] ?? false;
    appointments
      ..clear()
      ..addAll(
        (j['appointments'] as List? ?? []).map(
          (v) => DemoAppointment.fromJson(Map<String, dynamic>.from(v)),
        ),
      );
    _appointmentSyncPending = documents != null;
    final appointmentSync = syncAppointments();
    if (profileRepository != null) {
      try {
        final remote = await profileRepository.load(uid);
        if (remote == null) {
          await profileRepository.save(uid, _profileSnapshot());
        } else {
          _applyProfile(remote);
          await _saveLocal(notify: false);
          studentVerified = await ensurePublic?.call(remote) ?? false;
        }
      } catch (error) {
        // Firebase Auth has already succeeded. Keep the local/default profile so
        // a missing document, temporary outage or stale Rules cannot lock the
        // user out. The attached repository will retry on the next profile save.
        _profileSyncError = error;
      }
    }
    notifyListeners();
    await appointmentSync;
  }

  Future<void> save() => _saveLocal();

  Future<void> syncAppointments() async {
    final documents = _documents;
    if (documents == null || _syncingAppointments) return;
    _syncingAppointments = true;
    try {
      final remote = await documents.read('appointments');
      final serverIds = remote.map((entry) => entry['id']).toSet();
      var migrated = false;
      for (final local in appointments.toList()) {
        if (!serverIds.contains(local.id)) {
          final data = local.toJson();
          // Local paths from older test builds are device-specific.
          if (!_isRemoteUrl(local.image) &&
              !local.image.startsWith('assets/')) {
            data['image'] = '';
          }
          await documents.backfillAppointment(local.id, data);
          migrated = true;
        }
      }
      final synced = migrated ? await documents.read('appointments') : remote;
      if (!identical(documents, _documents)) return;
      appointments
        ..clear()
        ..addAll(synced.map(DemoAppointment.fromJson));
      appointments.sort((a, b) => b.id.compareTo(a.id));
      _appointmentSyncPending = false;
      await _saveLocal();
    } catch (_) {
      if (identical(documents, _documents)) {
        _appointmentSyncPending = true;
        notifyListeners();
      }
    } finally {
      if (identical(documents, _documents)) _syncingAppointments = false;
    }
  }

  Future<void> recordAppointment(
    DemoAppointment appointment, {
    String? status,
  }) async {
    final documents = _documents;
    final targetStatus = status ?? appointment.status;
    final data = {...appointment.toJson(), 'status': targetStatus};
    if (!_isRemoteUrl(appointment.image) &&
        !appointment.image.startsWith('assets/')) {
      data['image'] = '';
    }
    if (appointment.sellerUid.isNotEmpty &&
        appointment.sellerUid != _uid &&
        appointment.listing.startsWith('user-')) {
      await documents?.saveMeeting(appointment.id, data);
    } else {
      await documents?.write('appointments', appointment.id, data);
    }
    if (!identical(documents, _documents)) return;
    appointment.status = targetStatus;
    final index = appointments.indexWhere((item) => item.id == appointment.id);
    if (index == -1) {
      appointments.insert(0, appointment);
    } else {
      appointments[index] = appointment;
    }
    await _saveLocal();
  }

  bool get hasAppointmentSyncError => _appointmentSyncPending;

  Future<void> setPublicVisibility(String key, bool value) async {
    final previous = privacy[key];
    privacy[key] = value;
    try {
      await saveProfile(
        name: name,
        university: university,
        dorm: dorm,
        bio: bio,
        avatarPath: avatarPath,
      );
    } catch (_) {
      if (previous == null) {
        privacy.remove(key);
      } else {
        privacy[key] = previous;
      }
      rethrow;
    }
  }

  Future<void> retryProfile() async {
    final uid = _uid;
    final repository = _profileRepository;
    if (uid == null || repository == null) return;
    try {
      final remote = await repository.load(uid);
      if (_uid != uid) return;
      if (remote == null) {
        await repository.save(uid, _profileSnapshot());
      } else {
        _applyProfile(remote);
        studentVerified = await _ensurePublic?.call(remote) ?? false;
      }
      _profileSyncError = null;
      await _saveLocal();
    } catch (error) {
      _profileSyncError = error;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> saveProfile({
    required String name,
    required String university,
    required String dorm,
    required String bio,
    required String avatarPath,
  }) async {
    var resolvedAvatar = avatarPath;
    final repository = _profileRepository;
    final uid = _uid;
    if (repository != null && uid != null) {
      try {
        if (resolvedAvatar.isNotEmpty && !_isRemoteUrl(resolvedAvatar)) {
          if (_uploadedAvatarPath != resolvedAvatar ||
              _uploadedAvatarUrl == null) {
            final url = await repository.uploadAvatar(uid, resolvedAvatar);
            if (_uid != uid) return;
            _uploadedAvatarPath = resolvedAvatar;
            _uploadedAvatarUrl = url;
          }
          resolvedAvatar = _uploadedAvatarUrl!;
        }
        await repository.save(
          uid,
          AccountProfile(
            displayName: name,
            university: university,
            dorm: dorm,
            bio: bio,
            avatarUrl: resolvedAvatar,
            showName: showName,
            showSchool: showSchool,
            showAvatar: showAvatar,
          ),
        );
        if (_uid != uid) return;
        _profileSyncError = null;
        _uploadedAvatarPath = _uploadedAvatarUrl = null;
      } catch (error) {
        if (_uid == uid) {
          _profileSyncError = error;
          notifyListeners();
        }
        rethrow;
      }
    }
    this.name = name;
    this.university = university;
    this.dorm = dorm;
    this.bio = bio;
    this.avatarPath = resolvedAvatar;
    await _saveLocal();
  }

  Future<void> _saveLocal({bool notify = true}) async {
    final encoded = jsonEncode({
      'name': name,
      'university': university,
      'dorm': dorm,
      'bio': bio,
      'avatarPath': avatarPath,
      'privacy': privacy,
      'supportRequests': supportRequests,
      'extraNotifications': extraNotifications,
      'messages': messages,
      'reminders': reminders,
      'news': news,
      'readNotifications': readNotifications,
      'verificationRequested': verificationRequested,
      'appointments': appointments.map((v) => v.toJson()).toList(),
    });
    if (_prefs != null && !await _prefs!.setString(_key, encoded)) {
      throw StateError('Không lưu được dữ liệu trên thiết bị.');
    }
    if (notify) notifyListeners();
  }

  AccountProfile _profileSnapshot() => AccountProfile(
    displayName: name,
    university: university,
    dorm: dorm,
    bio: bio,
    avatarUrl: _isRemoteUrl(avatarPath) ? avatarPath : '',
    showName: showName,
    showSchool: showSchool,
    showAvatar: showAvatar,
  );

  void _applyProfile(AccountProfile profile) {
    name = profile.displayName;
    university = profile.university;
    dorm = profile.dorm;
    bio = profile.bio;
    avatarPath = profile.avatarUrl;
    privacy['name'] = profile.showName;
    privacy['school'] = profile.showSchool;
    privacy['avatar'] = profile.showAvatar;
  }

  static bool _isRemoteUrl(String value) =>
      value.startsWith('https://') || value.startsWith('http://');
}
