import 'package:latlong2/latlong.dart';

// Public landmarks from OpenStreetMap. Keep ids and microdegrees in sync with firestore.rules.
enum CampusPoint {
  c('vku-c', 'Khu C · VKU', 15974230, 108253040, 'Gặp bên ngoài tòa C'),
  e('vku-e', 'Khu E · VKU', 15975570, 108252270, 'Gặp bên ngoài tòa E'),
  bus(
    'vku-bus',
    'Bến xe buýt Việt Hàn',
    15973930,
    108254210,
    'Khu vực chờ xe buýt',
  );

  const CampusPoint(this.id, this.label, this.latE6, this.lngE6, this.hint);
  final String id, label, hint;
  final int latE6, lngE6;
  LatLng get position => LatLng(latE6 / 1e6, lngE6 / 1e6);
  double get campusKm =>
      const Distance().as(LengthUnit.Meter, c.position, position) / 1000;
  Map<String, dynamic> get data => {'id': id, 'latE6': latE6, 'lngE6': lngE6};
  static CampusPoint? named(String? label) =>
      values.where((p) => p.label == label).firstOrNull;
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
