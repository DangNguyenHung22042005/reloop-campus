import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  });
  final String id, title, price, image, seller, location, when, payment, mode;
  String status;
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'price': price,
    'image': image,
    'seller': seller,
    'location': location,
    'when': when,
    'payment': payment,
    'mode': mode,
    'status': status,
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
  AccountProfileRepository? _profileRepository;
  Object? _profileSyncError;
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

  Future<void> load(
    String uid, {
    AccountProfileRepository? profileRepository,
  }) async {
    _prefs = await SharedPreferences.getInstance();
    _key = 'demo-ui-$uid';
    _uid = uid;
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
    if (profileRepository != null) {
      try {
        final remote = await profileRepository.load(uid);
        if (remote == null) {
          await profileRepository.save(uid, _profileSnapshot());
        } else {
          _applyProfile(remote);
          await _saveLocal(notify: false);
        }
      } catch (error) {
        // Firebase Auth has already succeeded. Keep the local/default profile so
        // a missing document, temporary outage or stale Rules cannot lock the
        // user out. The attached repository will retry on the next profile save.
        _profileSyncError = error;
      }
    }
    notifyListeners();
  }

  Future<void> save() => _saveLocal();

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
          resolvedAvatar = await repository.uploadAvatar(uid, resolvedAvatar);
        }
        await repository.save(
          uid,
          AccountProfile(
            displayName: name,
            university: university,
            dorm: dorm,
            bio: bio,
            avatarUrl: resolvedAvatar,
          ),
        );
        _profileSyncError = null;
      } catch (error) {
        _profileSyncError = error;
        notifyListeners();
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
  );

  void _applyProfile(AccountProfile profile) {
    name = profile.displayName;
    university = profile.university;
    dorm = profile.dorm;
    bio = profile.bio;
    avatarPath = profile.avatarUrl;
  }

  static bool _isRemoteUrl(String value) =>
      value.startsWith('https://') || value.startsWith('http://');
}
