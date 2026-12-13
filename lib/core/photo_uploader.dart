import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http/http.dart' as http;

enum PhotoKind {
  avatar(
    String.fromEnvironment(
      'CLOUDINARY_AVATAR_PRESET',
      defaultValue: 'reloop_avatar',
    ),
    600,
    75,
    1024 * 1024,
  ),
  listing(
    String.fromEnvironment(
      'CLOUDINARY_LISTING_PRESET',
      defaultValue: 'reloop_listing',
    ),
    1080,
    80,
    2 * 1024 * 1024,
  );

  const PhotoKind(this.preset, this.edge, this.quality, this.maxBytes);
  final String preset;
  final int edge;
  final int quality;
  final int maxBytes;
}

class PhotoUploadException implements Exception {
  const PhotoUploadException(this.message);
  final String message;
  @override
  String toString() => message;
}

class UploadTask {
  UploadTask(this.progress);
  final void Function(int done, int total) progress;
  bool _cancelled = false;
  http.Client? _transport;
  void cancel() {
    _cancelled = true;
    _transport?.close();
  }

  void check() {
    if (_cancelled) {
      throw const PhotoUploadException(
        'Đã hủy tải ảnh. Bản nháp vẫn được giữ.',
      );
    }
  }
}

class PhotoUploader {
  const PhotoUploader({this.client});
  final http.Client? client;
  static const cloud = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: 'wcczxccd',
  );
  static const _emulated = String.fromEnvironment('FIREBASE_ENV') == 'emulator';

  Future<String> upload(
    String uid,
    String path,
    PhotoKind kind, {
    String? listingId,
    UploadTask? task,
  }) async {
    final bytes = await compress(path, kind);
    task?.check();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != uid) {
      throw const PhotoUploadException(
        'Phiên đăng nhập đã thay đổi. Hãy đăng nhập lại.',
      );
    }
    if (_emulated) {
      final token = await user.getIdToken();
      final folder = kind == PhotoKind.avatar
          ? 'avatar'
          : 'listingPhotos/$listingId';
      return send(
        bytes,
        kind,
        emulatorPath:
            'users/$uid/$folder/${DateTime.now().microsecondsSinceEpoch}.jpg',
        token: token,
        task: task,
      );
    }
    return send(bytes, kind, task: task);
  }

  static Future<Uint8List> compress(String path, PhotoKind kind) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromFilePath(path);
      late int width, height;
      try {
        final info = await ui.ImageDescriptor.encoded(buffer);
        width = info.width;
        height = info.height;
        info.dispose();
      } finally {
        buffer.dispose();
      }
      // The compressor fits both minimum dimensions, so preserve aspect ratio.
      final longest = width > height ? width : height;
      final scale = longest > kind.edge ? kind.edge / longest : 1.0;
      final result = await FlutterImageCompress.compressWithFile(
        path,
        minWidth: (width * scale).floor().clamp(1, kind.edge),
        minHeight: (height * scale).floor().clamp(1, kind.edge),
        quality: kind.quality,
        autoCorrectionAngle: true,
        keepExif: false,
      );
      if (result != null && result.isNotEmpty) return result;
    } on Exception {
      throw const PhotoUploadException(
        'Không đọc được ảnh. Hãy chọn ảnh JPG hoặc PNG khác.',
      );
    }
    throw const PhotoUploadException('Không nén được ảnh. Hãy chọn ảnh khác.');
  }

  Future<String> send(
    Uint8List bytes,
    PhotoKind kind, {
    String? emulatorPath,
    UploadTask? task,
    String? token,
  }) async {
    if (bytes.isEmpty || bytes.length > kind.maxBytes) {
      throw const PhotoUploadException(
        'Ảnh trống hoặc quá lớn sau khi nén. Hãy chọn ảnh khác.',
      );
    }
    task?.check();
    final transport = client ?? http.Client();
    task?._transport = transport;
    try {
      final http.BaseRequest request;
      if (emulatorPath != null) {
        const host = String.fromEnvironment(
          'FIREBASE_EMULATOR_HOST',
          defaultValue: '10.0.2.2',
        );
        final uri = Uri.http(
          '$host:9199',
          '/v0/b/demo-reloop-campus.appspot.com/o',
          {'uploadType': 'media', 'name': emulatorPath},
        );
        request = http.Request('POST', uri)
          ..headers.addAll({
            'Authorization': 'Firebase $token',
            'Content-Type': 'image/jpeg',
          })
          ..bodyBytes = bytes;
      } else {
        request =
            http.MultipartRequest(
                'POST',
                Uri.https('api.cloudinary.com', '/v1_1/$cloud/image/upload'),
              )
              ..fields['upload_preset'] = kind.preset
              ..files.add(
                http.MultipartFile.fromBytes(
                  'file',
                  bytes,
                  filename: 'photo.jpg',
                  contentType: http.MediaType('image', 'jpeg'),
                ),
              );
      }
      request.followRedirects = false;
      final response = await transport
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 45));
      task?.check();
      if (response.statusCode != 200) {
        throw PhotoUploadException(
          'Tải ảnh thất bại (HTTP ${response.statusCode}). Hãy thử lại.',
        );
      }
      final data = jsonDecode(response.body);
      if (data is Map) {
        if (emulatorPath != null && data['downloadTokens'] is String) {
          return request.url
              .replace(
                pathSegments: [...request.url.pathSegments, emulatorPath],
                queryParameters: {
                  'alt': 'media',
                  'token': data['downloadTokens'],
                },
              )
              .toString();
        }
        final url = data['secure_url'];
        if (emulatorPath == null &&
            url is String &&
            url.startsWith('https://res.cloudinary.com/$cloud/image/upload/') &&
            url.length <= 2048 &&
            data['public_id'] is String) {
          return url;
        }
      }
      throw const FormatException();
    } on TimeoutException {
      throw const PhotoUploadException(
        'Tải ảnh quá lâu. Kiểm tra mạng và thử lại.',
      );
    } on FormatException {
      throw const PhotoUploadException(
        'Dịch vụ ảnh trả về dữ liệu không hợp lệ.',
      );
    } on http.ClientException {
      task?.check();
      throw const PhotoUploadException(
        'Không kết nối được dịch vụ ảnh. Kiểm tra mạng và thử lại.',
      );
    } on IOException {
      throw const PhotoUploadException('Mất kết nối khi tải ảnh. Hãy thử lại.');
    } finally {
      task?._transport = null;
      if (client == null) transport.close();
    }
  }
}
