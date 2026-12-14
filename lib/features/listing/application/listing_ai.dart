import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../../marketplace/data/cover_palette.dart';

typedef Prediction = ({String label, double score});

class ProductHint {
  const ProductHint(this.name, this.category, this.tags);
  final String name, category, tags;
  String get description =>
      'Mình muốn tìm người dùng tiếp ${name.toLowerCase()}. Bạn có thể nhắn mình để xem thêm ảnh và hẹn gặp trong khuôn viên trường.';
}

const products = <String, ProductHint>{
  'table lamp|lampshade|spotlight': ProductHint(
    'Đèn bàn',
    'Nội thất',
    'đèn học, góc học tập',
  ),
  'folding chair': ProductHint('Ghế gấp', 'Nội thất', 'ghế xếp, ghế ngồi'),
  'rocking chair|barber chair|park bench': ProductHint(
    'Ghế ngồi',
    'Nội thất',
    'ghế, phòng trọ',
  ),
  'desk|dining table': ProductHint('Bàn học', 'Nội thất', 'bàn, góc học tập'),
  'bookcase': ProductHint('Kệ sách', 'Nội thất', 'giá sách, kệ'),
  'studio couch': ProductHint('Ghế sofa', 'Nội thất', 'ghế, phòng trọ'),
  'electric fan': ProductHint('Quạt điện', 'Điện tử', 'quạt, làm mát'),
  'book jacket|binder|bookshop|comic book': ProductHint(
    'Sách và tài liệu',
    'Sách',
    'sách, tài liệu học tập',
  ),
  'tricycle|mountain bike|bicycle-built-for-two|unicycle': ProductHint(
    'Xe đạp',
    'Di chuyển',
    'xe đạp, đi học',
  ),
  'crash helmet': ProductHint(
    'Mũ bảo hiểm',
    'Di chuyển',
    'nón bảo hiểm, đi học',
  ),
  'laptop|notebook': ProductHint(
    'Máy tính xách tay',
    'Điện tử',
    'laptop, máy tính',
  ),
  'computer keyboard|typewriter keyboard': ProductHint(
    'Bàn phím máy tính',
    'Điện tử',
    'keyboard, bàn phím',
  ),
  'mouse': ProductHint('Chuột máy tính', 'Điện tử', 'chuột, mouse'),
  'screen|monitor': ProductHint(
    'Màn hình máy tính',
    'Điện tử',
    'màn hình, monitor',
  ),
  'desktop computer': ProductHint('Máy tính để bàn', 'Điện tử', 'PC, máy tính'),
  'cellular telephone|hand-held computer': ProductHint(
    'Điện thoại',
    'Điện tử',
    'điện thoại, smartphone',
  ),
  'digital watch|analog clock|digital clock|wall clock': ProductHint(
    'Đồng hồ',
    'Điện tử',
    'đồng hồ, xem giờ',
  ),
  'loudspeaker|radio': ProductHint('Loa nghe nhạc', 'Điện tử', 'loa, âm thanh'),
  'microphone': ProductHint('Micro thu âm', 'Điện tử', 'micro, âm thanh'),
  'reflex camera|Polaroid camera': ProductHint(
    'Máy ảnh',
    'Điện tử',
    'máy ảnh, camera',
  ),
  'printer': ProductHint('Máy in', 'Điện tử', 'máy in, in ấn'),
  'television': ProductHint('Ti vi', 'Điện tử', 'tivi, màn hình'),
  'projector': ProductHint('Máy chiếu', 'Điện tử', 'máy chiếu, thuyết trình'),
  'backpack': ProductHint('Ba lô', 'Thời trang', 'balo, túi đi học'),
  'purse|mailbag': ProductHint('Túi xách', 'Thời trang', 'túi, phụ kiện'),
  'wallet': ProductHint('Ví đựng tiền', 'Thời trang', 'ví, phụ kiện'),
  'running shoe|sandal': ProductHint('Giày dép', 'Thời trang', 'giày, dép'),
  'jersey|sweatshirt|cardigan': ProductHint(
    'Áo mặc hằng ngày',
    'Thời trang',
    'áo, quần áo',
  ),
  'jean': ProductHint('Quần jeans', 'Thời trang', 'quần bò, jeans'),
  'gown|miniskirt|overskirt': ProductHint('Váy đầm', 'Thời trang', 'váy, đầm'),
};

class PhotoIdeas {
  const PhotoIdeas(this.options, this.tone, this.uncertain);
  final List<ProductHint> options;
  final CoverTone? tone;
  final bool uncertain;
  factory PhotoIdeas.rank(List<Prediction> predictions, CoverTone? tone) {
    final scores = <ProductHint, double>{};
    for (final p in predictions) {
      for (final entry in products.entries) {
        if (entry.key.split('|').contains(p.label)) {
          scores.update(
            entry.value,
            (v) => v + p.score,
            ifAbsent: () => p.score,
          );
          break;
        }
      }
    }
    final ranked = scores.entries.where((e) => e.value >= 0.04).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final uncertain =
        ranked.isEmpty ||
        ranked.first.value < 0.30 ||
        (ranked.length > 1 && ranked.first.value - ranked[1].value < 0.10);
    return PhotoIdeas(
      ranked.take(3).map((e) => e.key).toList(),
      tone,
      uncertain,
    );
  }
}

Future<PhotoIdeas> analyzeListingPhoto(String path) async {
  if (path.startsWith('http')) throw ArgumentError('Chỉ dùng ảnh cục bộ.');
  final bytes = path.startsWith('assets/')
      ? (await rootBundle.load(path)).buffer.asUint8List()
      : await File(path).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: 384);
  late final ByteData? pixels;
  try {
    final image = (await codec.getNextFrame()).image;
    try {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      final side = image.width < image.height ? image.width : image.height;
      canvas.drawImageRect(
        image,
        ui.Rect.fromCenter(
          center: ui.Offset(image.width / 2, image.height / 2),
          width: side.toDouble(),
          height: side.toDouble(),
        ),
        const ui.Rect.fromLTWH(0, 0, 224, 224),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      final picture = recorder.endRecording();
      try {
        final crop = await picture.toImage(224, 224);
        try {
          pixels = await crop.toByteData(format: ui.ImageByteFormat.rawRgba);
        } finally {
          crop.dispose();
        }
      } finally {
        picture.dispose();
      }
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
  if (pixels == null) throw StateError('Không đọc được ảnh');
  final model = await rootBundle.load('assets/ai/efficientnet_lite0.tflite');
  final labels = (await rootBundle.loadString('assets/ai/labels.txt'))
      .trim()
      .split(RegExp(r'\r?\n'));
  final results = await compute(_infer, (
    model: model.buffer.asUint8List(),
    rgba: pixels.buffer.asUint8List(),
    labels: labels,
  ));
  return PhotoIdeas.rank(results, await CoverPalette.detect(path));
}

List<Prediction> _infer(
  ({Uint8List model, Uint8List rgba, List<String> labels}) input,
) {
  final dir = Directory.systemTemp.createTempSync('reloop-ai-');
  final file = File('${dir.path}/classifier.tflite');
  try {
    file.writeAsBytesSync(input.model);
    final engine = Interpreter.fromFile(file);
    try {
      final rgb = Uint8List(224 * 224 * 3);
      for (int i = 0, j = 0; i < input.rgba.length; i += 4) {
        rgb[j++] = input.rgba[i];
        rgb[j++] = input.rgba[i + 1];
        rgb[j++] = input.rgba[i + 2];
      }
      engine.getInputTensor(0).data = rgb;
      engine.invoke();
      final scores = engine.getOutputTensor(0).data;
      if (scores.length != input.labels.length) throw StateError('Sai bộ nhãn');
      final ids = List.generate(scores.length, (i) => i)
        ..sort((a, b) => scores[b].compareTo(scores[a]));
      return [
        for (final i in ids.take(8))
          (label: input.labels[i], score: scores[i] / 256),
      ];
    } finally {
      engine.close();
    }
  } finally {
    if (file.existsSync()) file.deleteSync();
    dir.deleteSync();
  }
}
