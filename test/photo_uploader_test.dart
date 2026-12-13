import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reloop_campus/core/photo_uploader.dart';
import 'package:reloop_campus/features/account/data/account_documents.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';
import 'package:reloop_campus/features/marketplace/data/owned_listings_repository.dart';

const url =
    'https://res.cloudinary.com/${PhotoUploader.cloud}/image/upload/v1/photo.jpg';

void main() {
  final bytes = Uint8List.fromList([1, 2, 3]);
  for (final kind in PhotoKind.values) {
    test('unsigned multipart ${kind.name} uses its preset and secure URL', () async {
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://api.cloudinary.com/v1_1/${PhotoUploader.cloud}/image/upload',
        );
        expect(request.headers.containsKey('authorization'), isFalse);
        final body = latin1.decode(request.bodyBytes);
        expect(body, contains('name="upload_preset"'));
        expect(body, contains(kind.preset));
        expect(body, contains('name="file"'));
        expect(body, isNot(contains('api_secret')));
        return http.Response(
          jsonEncode({'secure_url': url, 'public_id': 'photo'}),
          200,
        );
      });
      expect(await PhotoUploader(client: client).send(bytes, kind), url);
    });
  }
  test('rejects oversize, foreign URLs and server errors', () async {
    var calls = 0;
    final uploader = PhotoUploader(
      client: MockClient((_) async {
        calls++;
        return http.Response(
          '{"secure_url":"https://other.example/photo","public_id":"id"}',
          calls == 1 ? 200 : 400,
        );
      }),
    );
    for (final data in [Uint8List(1024 * 1024 + 1), bytes, bytes]) {
      await expectLater(
        uploader.send(data, PhotoKind.avatar),
        throwsA(isA<PhotoUploadException>()),
      );
    }
    expect(calls, 2);
  });
  test('emulator upload stays local and encodes object path', () async {
    final uploader = PhotoUploader(
      client: MockClient((req) async {
        expect(req.url.port, 9199);
        expect(req.url.queryParameters['name'], 'users/u/avatar/x.jpg');
        expect(req.headers['authorization'], 'Firebase token');
        return http.Response('{"downloadTokens":"abc"}', 200);
      }),
    );
    final result = await uploader.send(
      bytes,
      PhotoKind.avatar,
      emulatorPath: 'users/u/avatar/x.jpg',
      token: 'token',
    );
    expect(Uri.parse(result).pathSegments.last, 'users/u/avatar/x.jpg');
    expect(Uri.parse(result).queryParameters['token'], 'abc');
  });
  test(
    'retry and edit preserve old assets, URL order and previous uploads',
    () async {
      final docs = _Docs();
      final photos = _Photos();
      final repo = OwnedListingsRepository('u', docs, uploader: photos);
      const old = 'https://firebasestorage.googleapis.com/v0/old';
      final listing = MockListingRepository().getAllListings().first.copyWith(
        imageUrls: ['assets/v2/lamp.webp', '/local.jpg', old],
      );
      await expectLater(repo.save(listing), throwsStateError);
      final saved = await repo.save(listing);
      await repo.save(saved);
      expect(photos.calls, 1);
      expect((await repo.load(MockListingRepository.linh)).single.imageUrls, [
        'assets/v2/lamp.webp',
        url,
        old,
      ]);
    },
  );
}

class _Photos extends PhotoUploader {
  int calls = 0;
  @override
  Future<String> upload(
    String uid,
    String path,
    PhotoKind kind, {
    String? listingId,
    UploadTask? task,
  }) async {
    expect(kind, PhotoKind.listing);
    expect(path, '/local.jpg');
    calls++;
    return url;
  }
}

class _Docs implements AccountDocuments {
  bool fail = true;
  late Map<String, dynamic> row;
  @override
  Future<void> write(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) async {
    if (fail) {
      fail = false;
      throw StateError('offline');
    }
    row = {'id': id, ...data};
  }

  @override
  Future<List<Map<String, dynamic>>> read(String collection) async => [row];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
