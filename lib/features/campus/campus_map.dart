import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import 'campus_point.dart';

Future<void> _open(BuildContext context, Uri link) async {
  try {
    if (await launchUrl(link, mode: LaunchMode.externalApplication)) return;
  } on Exception {
    // Keep the point label available if no browser or map app is installed.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Không mở được liên kết. Hãy kiểm tra ứng dụng bản đồ hoặc trình duyệt.',
        ),
      ),
    );
  }
}

class DirectionsButton extends StatelessWidget {
  const DirectionsButton(this.point, {super.key});
  final CampusPoint point;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => _open(context, point.directions),
    icon: const Icon(Icons.directions_walk),
    label: const Text('Chỉ đường'),
  );
}

// Return only the closest public landmark. No GPS sample enters app state or network requests.
Future<CampusPoint?> closestPoint(Iterable<CampusPoint> points) async {
  if (points.isEmpty || !await Geolocator.isLocationServiceEnabled()) {
    return null;
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission != LocationPermission.whileInUse &&
      permission != LocationPermission.always) {
    return null;
  }
  final sample = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 10),
    ),
  );
  final origin = LatLng(sample.latitude, sample.longitude);
  double distance(CampusPoint p) => const Distance()(origin, p.position);
  return points.reduce((a, b) => distance(a) <= distance(b) ? a : b);
}

class CampusMap extends StatefulWidget {
  const CampusMap({
    super.key,
    required this.points,
    required this.selected,
    required this.onSelect,
    this.locate = closestPoint,
    this.tiles = true,
  });
  final Map<CampusPoint, int> points;
  final CampusPoint? selected;
  final ValueChanged<CampusPoint> onSelect;
  final Future<CampusPoint?> Function(Iterable<CampusPoint>) locate;
  final bool tiles;
  @override
  State<CampusMap> createState() => _CampusMapState();
}

class _CampusMapState extends State<CampusMap> {
  @override
  void didUpdateWidget(CampusMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.selected;
    if (next != null && next != oldWidget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.move(next.position, 18.5);
      });
    }
  }

  // Group intersecting touch targets. Tapping a group always permits direct selection.
  List<List<CampusPoint>> _groups(MapCamera camera) {
    final groups = <List<CampusPoint>>[];
    for (final p in widget.points.keys) {
      final offset = camera.latLngToScreenOffset(p.position);
      final group = groups.where((g) {
        final delta = offset - camera.latLngToScreenOffset(g.first.position);
        return delta.dx.abs() < 48 && delta.dy.abs() < 48;
      }).firstOrNull;
      if (group == null) {
        groups.add([p]);
      } else {
        group.add(p);
      }
    }
    return groups;
  }

  Future<void> _choose(List<CampusPoint> group) async {
    if (group.length == 1) {
      widget.onSelect(group.single);
      return;
    }
    final chosen = await showModalBottomSheet<CampusPoint>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheet) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Chọn điểm VKU', style: Theme.of(sheet).textTheme.titleLarge),
            for (final p in group)
              ListTile(
                leading: CircleAvatar(child: FittedBox(child: Text(p.code))),
                title: Text(p.label),
                subtitle: Text(p.hint),
                trailing: widget.points[p] == 0
                    ? null
                    : Text('${widget.points[p]} tin'),
                onTap: () => Navigator.pop(sheet, p),
              ),
          ],
        ),
      ),
    );
    if (mounted && chosen != null) widget.onSelect(chosen);
  }

  Widget _markers(MapCamera camera) => MarkerLayer(
    markers: [for (final group in _groups(camera)) _marker(group)],
  );

  Marker _marker(List<CampusPoint> group) {
    final active = group.contains(widget.selected);
    final clustered = group.length > 1;
    final total = group.fold<int>(0, (n, p) => n + (widget.points[p] ?? 0));
    final point = group.first;
    final fg = active ? AppColors.forest : AppColors.cream;
    final title = group.map((p) => p.label).join(' / ');
    return Marker(
      point: point.position,
      width: 48,
      height: 48,
      child: Tooltip(
        message: title,
        child: InkResponse(
          onTap: () => _choose(group),
          child: Center(
            child: Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? AppColors.lime : AppColors.forest,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(blurRadius: 6, color: Colors.black26),
                ],
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (clustered)
                      Icon(Icons.layers_rounded, size: 15, color: fg),
                    Text(
                      clustered
                          ? (total > 0 ? '$total tin' : '${group.length} điểm')
                          : point.code,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: clustered ? 11 : 14,
                        color: fg,
                      ),
                    ),
                    if (!clustered && total > 0)
                      Text(
                        '$total tin',
                        style: TextStyle(
                          color: fg,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  final controller = MapController();
  bool locating = false, failed = false;
  int attempt = 0;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _nearest() async {
    setState(() => locating = true);
    CampusPoint? nearest;
    try {
      nearest = await widget.locate(widget.points.keys);
    } catch (_) {
      nearest = null;
    }
    if (!mounted) return;
    setState(() => locating = false);
    if (nearest == null || !widget.points.containsKey(nearest)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Không có vị trí. Bạn vẫn có thể chọn điểm trên bản đồ hoặc danh sách.',
          ),
        ),
      );
      return;
    }
    controller.move(nearest.position, 18.5);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Điểm gần nhất  ·  ${nearest.label}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fit = CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(
        CampusPoint.values.map((p) => p.position).toList(),
      ),
      padding: const EdgeInsets.fromLTRB(34, 40, 38, 54),
      maxZoom: 18,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: 270,
            child: Stack(
              fit: StackFit.expand,
              children: [
                FlutterMap(
                  mapController: controller,
                  options: MapOptions(
                    initialCameraFit: fit,
                    minZoom: 15,
                    maxZoom: 19,
                    backgroundColor: AppColors.mint,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                  children: [
                    if (widget.tiles)
                      TileLayer(
                        key: ValueKey(attempt),
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.reloop_campus (ReLoop Campus VKU; github.com/DangNguyenHung22042005/reloop-campus)',
                        panBuffer: 0,
                        maxNativeZoom: 19,
                        errorTileCallback: (_, _, _) {
                          if (!failed) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted && !failed) {
                                setState(() => failed = true);
                              }
                            });
                          }
                        },
                      ),
                    Builder(
                      builder: (context) => _markers(MapCamera.of(context)),
                    ),
                  ],
                ),
                Positioned(
                  right: 6,
                  top: 6,
                  child: IconButton.filled(
                    tooltip: 'Về VKU',
                    onPressed: () => controller.fitCamera(fit),
                    icon: const Icon(Icons.center_focus_strong),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  left: 0,
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Material(
                      color: Colors.white,
                      child: InkWell(
                        onTap: () => _open(
                          context,
                          Uri.https('www.openstreetmap.org', '/copyright'),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Text(
                            '© OpenStreetMap contributors',
                            style: TextStyle(
                              color: AppColors.forest,
                              fontSize: 11,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (failed)
          TextButton.icon(
            onPressed: () => setState(() {
              failed = false;
              attempt++;
            }),
            icon: const Icon(Icons.refresh),
            label: const Text('Chưa tải đủ bản đồ. Thử lại'),
          ),
        TextButton.icon(
          onPressed: locating ? null : _nearest,
          icon: const Icon(Icons.near_me_outlined),
          label: Text(locating ? 'Đang định vị…' : 'Tìm điểm gần tôi'),
        ),
        Text(
          'Mốc VKU gần đúng · Nam Kỳ Khởi Nghĩa, Đà Nẵng. GPS chỉ dùng trên máy khi bạn bấm tìm điểm gần.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class CampusPicker extends StatefulWidget {
  const CampusPicker({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;
  @override
  State<CampusPicker> createState() => _CampusPickerState();
}

class _CampusPickerState extends State<CampusPicker> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    final selected = CampusPoint.named(widget.value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton.icon(
          onPressed: () => setState(() => expanded = !expanded),
          icon: const Icon(Icons.map_outlined),
          label: Text(expanded ? 'Thu gọn bản đồ' : 'Chọn trên bản đồ VKU'),
        ),
        if (expanded)
          CampusMap(
            points: {for (final p in CampusPoint.values) p: 0},
            selected: selected,
            onSelect: (p) => widget.onChanged(p.label),
          ),
        if (selected == null && widget.value.isNotEmpty)
          Text('Địa điểm cũ · ${widget.value} (chưa có tọa độ)'),
        for (final p in CampusPoint.values) ...[
          if (p == CampusPoint.a || p == CampusPoint.v || p == CampusPoint.dorm)
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 6),
              child: Text(
                p == CampusPoint.a
                    ? 'Khu K'
                    : p == CampusPoint.v
                    ? 'Khu V'
                    : 'Ký túc xá và xe buýt',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          Card(
            color: selected == p ? AppColors.mint : null,
            child: ListTile(
              textColor: selected == p ? AppColors.forest : null,
              iconColor: selected == p ? AppColors.forest : null,
              leading: Icon(
                selected == p ? Icons.check_circle : Icons.place_outlined,
              ),
              title: Text(p.label),
              subtitle: Text(p.hint),
              onTap: () => widget.onChanged(p.label),
            ),
          ),
        ],
        if (selected != null) DirectionsButton(selected),
      ],
    );
  }
}
