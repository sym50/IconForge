import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:deskmint/services/itunes_search.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _response(List<Map<String, Object>> results) =>
    Uint8List.fromList(utf8.encode(jsonEncode({'results': results})));

void main() {
  test(
    'merges stores, ranks app names, and falls back to a smaller image',
    () async {
      final requests = <Uri>[];
      final service = ITunesSearch(
        fetch: (uri) async {
          requests.add(uri);
          if (uri.host != 'itunes.apple.com') {
            if (uri.path.endsWith('512.png'))
              throw const HttpException('Unavailable');
            return Uint8List.fromList([1, 2, 3]);
          }

          if (uri.queryParameters['country'] == 'cn') {
            throw const HttpException('Store unavailable');
          }
          return _response([
            {
              'trackName': 'Focus',
              'bundleId': 'example.focus',
              'artworkUrl100': 'https://is1-ssl.mzstatic.com/focus.png',
            },
            {
              'trackName': 'Firefox',
              'bundleId': 'org.mozilla.firefox',
              'artworkUrl512': 'https://is1-ssl.mzstatic.com/firefox512.png',
              'artworkUrl100': 'https://is1-ssl.mzstatic.com/firefox100.png',
            },
            {'trackName': 'Missing icon'},
          ]);
        },
      );
      final results = await service.search(' Firefox ');
      expect(requests, hasLength(4));
      expect(
        requests.every((uri) => uri.queryParameters['term'] == 'Firefox'),
        isTrue,
      );
      expect(results.map((item) => item.name), ['Firefox', 'Focus']);
      expect(await service.loadArtwork(results.first), [1, 2, 3]);
      expect(requests.last.path, endsWith('firefox100.png'));
    },
  );

  test(
    'reports a connection error separately from valid empty results',
    () async {
      final failing = ITunesSearch(
        fetch: (_) async => throw const SocketException('offline'),
      );
      await expectLater(
        failing.search('Firefox'),
        throwsA(isA<HttpException>()),
      );

      final empty = ITunesSearch(fetch: (_) async => _response([]));
      expect(await empty.search('Firefox'), isEmpty);
    },
  );
}
