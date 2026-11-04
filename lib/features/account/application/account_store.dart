import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  Future<void> load(String uid) async {
    _prefs = await SharedPreferences.getInstance();
    _key = 'demo-ui-$uid';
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
    notifyListeners();
  }

  Future<void> save() async {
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
    notifyListeners();
  }
}
