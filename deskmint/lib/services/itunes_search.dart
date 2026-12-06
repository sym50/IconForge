import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class ITunesIcon {
  final String name;
  final String artist;
  final Uri thumbnail;
  final Uri artwork;

  const ITunesIcon({
    required this.name,
    required this.artist,
    required this.thumbnail,
    required this.artwork,
  });
}

class ITunesSearch {
  final Future<Uint8List> Function(Uri)? fetch;
  const ITunesSearch({this.fetch});

  Future<List<ITunesIcon>> search(String term) async {
    final query = term.trim();
    if (query.isEmpty) return [];
    final replies = await Future.wait([
      for (final country in ['cn', 'us'])
        for (final entity in ['software', 'macSoftware'])
          _searchStore(query, country, entity),
    ]);
    if (replies.every((reply) => reply == null)) {
      throw const HttpException('No iTunes storefront responded');
    }

    final unique = <String, ITunesIcon>{};
    for (final reply in replies.nonNulls) {
      for (final entry in reply.entries) {
        unique.putIfAbsent(entry.key, () => entry.value);
      }
    }
    final foldedQuery = query.toLowerCase();
    int rank(ITunesIcon icon) {
      final name = icon.name.toLowerCase();
      if (name == foldedQuery) return 0;
      if (name.startsWith(foldedQuery)) return 1;
      if (name.contains(foldedQuery)) return 2;
      return 3;
    }

    final results = unique.values.indexed.toList();
    results.sort((a, b) {
      final priority = rank(a.$2).compareTo(rank(b.$2));
      return priority == 0 ? a.$1.compareTo(b.$1) : priority;
    });
    return results.take(24).map((result) => result.$2).toList();
  }

  Future<Uint8List> loadArtwork(ITunesIcon icon) async {
    try {
      return await _read(icon.artwork);
    } catch (_) {
      if (icon.artwork == icon.thumbnail) rethrow;
      return _read(icon.thumbnail);
    }
  }

  Future<Map<String, ITunesIcon>?> _searchStore(
    String term,
    String country,
    String entity,
  ) async {
    final uri = Uri.https('itunes.apple.com', '/search', {
      'term': term,
      'country': country,
      'entity': entity,
      'limit': '15',
    });
    try {
      final payload = jsonDecode(utf8.decode(await _read(uri)));
      if (payload is! Map || payload['results'] is! List) return null;
      final icons = <String, ITunesIcon>{};
      for (final item in payload['results'] as List) {
        if (item is! Map || item['trackName'] is! String) continue;
        final name = item['trackName'] as String;
        final large = _appleArtwork(item['artworkUrl512']);
        final small =
            _appleArtwork(item['artworkUrl100']) ??
            _appleArtwork(item['artworkUrl60']);
        final artwork = large ?? small;
        if (name.isEmpty || artwork == null) continue;
        final artist = item['artistName'] is String
            ? item['artistName'] as String
            : '';
        final key = item['bundleId'] ?? item['trackId'] ?? '$name:$artist';
        icons.putIfAbsent(
          key.toString(),
          () => ITunesIcon(
            name: name,
            artist: artist,
            thumbnail: small ?? artwork,
            artwork: artwork,
          ),
        );
      }
      return icons;
    } catch (_) {
      return null;
    }
  }

  Uri? _appleArtwork(Object? value) {
    if (value is! String) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http'))
      return null;
    if (!uri.host.endsWith('.mzstatic.com') &&
        !uri.host.endsWith('.itunes.apple.com'))
      return null;
    return uri.replace(scheme: 'https');
  }

  Future<Uint8List> _read(Uri uri) {
    final override = fetch;
    return override == null ? _download(uri) : override(uri);
  }

  static Future<Uint8List> _download(Uri uri) async {
    const timeout = Duration(seconds: 18);
    const maxBytes = 5 * 1024 * 1024;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..findProxy = HttpClient.findProxyFromEnvironment
      ..userAgent = 'DeskMint/2 iTunes artwork search';
    try {
      return await (() async {
        final request = await client.getUrl(uri);
        request.maxRedirects = 3;
        final response = await request.close();
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException('HTTP ${response.statusCode}', uri: uri);
        }
        final bytes = BytesBuilder(copy: false);
        await for (final block in response) {
          if (bytes.length + block.length > maxBytes) {
            throw const FormatException('iTunes response is too large');
          }
          bytes.add(block);
        }
        return bytes.takeBytes();
      })().timeout(timeout);
    } finally {
      client.close(force: true);
    }
  }
}
