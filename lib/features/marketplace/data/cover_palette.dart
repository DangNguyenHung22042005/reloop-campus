import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/marketplace_models.dart';

enum CoverTone {
  mint(AppColors.mint),
  lavender(AppColors.lavender),
  cream(AppColors.cream),
  coral(AppColors.coral),
  sky(Color(0xFFD6E8FA)),
  blush(Color(0xFFFADCE5));

  const CoverTone(this.color);
  final Color color;
  String get hex =>
      '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

  static CoverTone? parse(String? value) =>
      values.where((tone) => tone.hex == value).firstOrNull;

  static CoverTone fallback(String category) => switch (category) {
    'Sách' => cream,
    'Di chuyển' => coral,
    'Thời trang' => lavender,
    'Điện tử' => sky,
    _ => mint,
  };
}

class CoverPalette {
  // Store only small, immutable URL/asset results. Local paths may be reused.
  static final _cache = <String, Future<CoverTone?>>{};
  static final _ready = <String, CoverTone>{};
  static CoverTone? cached(String source) =>
      _ready[Listing.thumbnailFor(source)];
  static Future<CoverTone?> detect(String source) {
    if (!source.startsWith('assets/') && !source.startsWith('http')) {
      return _read(source);
    }
    final key = Listing.thumbnailFor(source);
    if (_cache.containsKey(key)) return _cache[key]!;
    if (_cache.length >= 128) {
      _ready.remove(_cache.keys.first);
      _cache.remove(_cache.keys.first);
    }
    final result = _read(key, onFailure: () => _cache.remove(key));
    _cache[key] = result;
    result.then((tone) {
      if (!identical(_cache[key], result)) return;
      if (tone != null) _ready[key] = tone;
    });
    return result;
  }

  static Future<CoverTone?> _read(
    String source, {
    void Function()? onFailure,
  }) async {
    try {
      if (source.startsWith('assets/')) {
        return await decode(
          (await rootBundle.load(source)).buffer.asUint8List(),
        );
      }
      final file = source.startsWith('http')
          ? await DefaultCacheManager().getSingleFile(source)
          : File(source);
      return await decode(await file.readAsBytes());
    } catch (_) {
      onFailure?.call();
      // Color extraction should never prevent publishing or viewing a listing.
      return null;
    }
  }

  static Future<CoverTone?> decode(Uint8List bytes) async {
    const size = 32;
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: size,
      targetHeight: size,
    );
    try {
      final image = (await codec.getNextFrame()).image;
      try {
        final pixels = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        if (pixels == null) return null;
        // Median channels from the outer 1/8 resist small foreground objects.
        final channels = List.generate(3, (_) => <int>[]);
        for (var y = 0; y < size; y++) {
          for (var x = 0; x < size; x++) {
            if (x >= 4 && x < 28 && y >= 4 && y < 28) continue;
            final offset = (y * size + x) * 4;
            if (pixels.getUint8(offset + 3) < 230) continue;
            for (var i = 0; i < 3; i++) {
              channels[i].add(pixels.getUint8(offset + i));
            }
          }
        }
        if (channels.first.length < 64) return null;
        final rgb = channels.map((c) => (c..sort())[c.length ~/ 2]).toList();
        return classify(rgb[0], rgb[1], rgb[2]);
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  static CoverTone? classify(int r, int g, int b) {
    final rgb = [r, g, b]..sort();
    final range = rgb.last - rgb.first;
    if (range < 14 || rgb.last < 40) return null;
    final hue =
        (60 *
            (rgb.last == r
                ? (g - b) / range
                : rgb.last == g
                ? 2 + (b - r) / range
                : 4 + (r - g) / range)) %
        360;
    return switch (hue) {
      < 26 || >= 347 => CoverTone.coral,
      < 68 => CoverTone.cream,
      < 177 => CoverTone.mint,
      < 250 => CoverTone.sky,
      < 300 => CoverTone.lavender,
      _ => CoverTone.blush,
    };
  }
}
