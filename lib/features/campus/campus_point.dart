import 'package:latlong2/latlong.dart';

// Public landmarks from OpenStreetMap. Keep ids and microdegrees in sync with firestore.rules.
enum CampusPoint {
  a(
    'vku-ka',
    'Khu K · Tòa A',
    15974591,
    108252280,
    'Gặp bên ngoài tòa A',
    'KA',
  ),
  b(
    'vku-kb',
    'Khu K · Tòa B',
    15974569,
    108253023,
    'Gặp bên ngoài tòa B',
    'KB',
  ),
  c('vku-c', 'Khu K · Tòa C', 15974230, 108253040, 'Gặp bên ngoài tòa C', 'KC'),
  d(
    'vku-kd',
    'Khu K · Tòa D',
    15975568,
    108253015,
    'Gặp bên ngoài tòa D',
    'KD',
  ),
  e('vku-e', 'Khu K · Tòa E', 15975570, 108252270, 'Gặp bên ngoài tòa E', 'KE'),
  v(
    'vku-v-gate',
    'Cổng khu V · Tòa A',
    15972914,
    108249943,
    'Hẹn ở cổng khu V, không phải cửa tòa A',
    'V',
  ),
  dorm(
    'vku-dorm-north',
    'KTX VKU · Lối phía bắc',
    15973931,
    108251904,
    'Gặp bên ngoài khu ở, phía bắc ký túc xá',
    'KTX',
  ),
  bus(
    'vku-bus',
    'Bến xe buýt Việt Hàn',
    15973930,
    108254210,
    'Khu vực chờ xe buýt',
    'Bus',
  );

  const CampusPoint(
    this.id,
    this.label,
    this.latE6,
    this.lngE6,
    this.hint,
    this.code,
  );
  final String id, label, hint, code;
  final int latE6, lngE6;
  LatLng get position => LatLng(latE6 / 1e6, lngE6 / 1e6);
  double get campusKm =>
      const Distance().as(LengthUnit.Meter, c.position, position) / 1000;
  Map<String, dynamic> get data => {'id': id, 'latE6': latE6, 'lngE6': lngE6};
  static CampusPoint? named(String? label) => switch (label) {
    'Khu C · VKU' => c,
    'Khu E · VKU' => e,
    _ => values.where((p) => p.label == label).firstOrNull,
  };
  static CampusPoint? decode(dynamic data, String? label) {
    final p = named(label);
    if (p == null || data is! Map || data.length != 3) return null;
    return p.data.entries.every((entry) => data[entry.key] == entry.value)
        ? p
        : null;
  }

  Uri get directions => Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': '${position.latitude},${position.longitude}',
    'travelmode': 'walking',
  });
}
