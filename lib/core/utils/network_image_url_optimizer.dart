enum NetworkImagePreset { mini, thumb, player }

class NetworkImageUrlOptimizer {
  static String optimize(String rawUrl, NetworkImagePreset preset) {
    final url = rawUrl.trim();
    if (url.isEmpty) return url;

    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || !uri.isAbsolute) return url;

    final host = uri.host.toLowerCase();
    final side = switch (preset) {
      NetworkImagePreset.mini => 200,
      NetworkImagePreset.thumb => 360,
      NetworkImagePreset.player => 900,
    };

    // Simplecast: paths like .../3000x3000/cover.jpg force multi‑MB downloads.
    if (host.contains('simplecastcdn.com')) {
      final shrunk = _shrinkFirstPathDimension(uri.path, side);
      if (shrunk != uri.path) {
        return uri.replace(path: shrunk).toString();
      }
    }

    // BBC Podcasts / iChef: .../ic/3000x3000/...
    if (host.contains('ichef.bbci.co.uk')) {
      final shrunk = uri.path.replaceFirstMapped(
        RegExp(r'/images/ic/(\d{3,4})x(\d{3,4})/'),
        (m) {
          final w = int.tryParse(m.group(1)!) ?? 0;
          final h = int.tryParse(m.group(2)!) ?? 0;
          if (w <= side && h <= side) return m.group(0)!;
          return '/images/ic/${side}x$side/';
        },
      );
      if (shrunk != uri.path) {
        return uri.replace(path: shrunk).toString();
      }
    }

    // Omny Studio artwork (?size=Large pulls big binaries).
    if (host.contains('omnycontent.com')) {
      final q = Map<String, String>.from(uri.queryParameters);
      final sizeParam = q['size']?.toLowerCase();
      if (sizeParam == 'large' || sizeParam == 'xlarge') {
        q['size'] = preset == NetworkImagePreset.thumb ? 'Small' : 'Medium';
        return uri.replace(queryParameters: q).toString();
      }
    }

    // Imgix-backed sources (e.g. megaphone.imgix.net)
    //
    // Do not use `auto=format`: it can return AVIF/WebP. Android's
    // ImageDecoder often throws DecodeException / "unimplemented" for those
    // payloads on some API levels and emulators. JPEG is universally decoded.
    if (host.contains('imgix.net')) {
      return _withQuery(uri, {
        'fit': 'crop',
        'fm': 'jpg',
        'q': '80',
        'auto': 'compress',
        ..._sizeParamsForPreset(preset),
      }).toString();
    }

    // WordPress Photon/Jetpack style endpoints can use width hints.
    if (host.contains('wp.com')) {
      return _withQuery(uri, {
        ..._sizeParamsForPreset(preset),
      }).toString();
    }

    // Podeo media CDN — request a smaller variant when possible.
    if (host.contains('podeo.co')) {
      return _withQuery(uri, {
        ..._sizeParamsForPreset(preset),
      }).toString();
    }

    // Cloudinary-style transforms in path (e.g. .../upload/w_360,.../file.jpg).
    if (host.contains('res.cloudinary.com')) {
      return _withQuery(uri, {
        ..._sizeParamsForPreset(preset),
      }).toString();
    }

    return url;
  }

  static String _shrinkFirstPathDimension(String path, int target) {
    return path.replaceFirstMapped(RegExp(r'/(\d{3,4})x(\d{3,4})/'), (m) {
      final w = int.tryParse(m.group(1)!) ?? 0;
      final h = int.tryParse(m.group(2)!) ?? 0;
      if (w <= target && h <= target) return m.group(0)!;
      return '/${target}x$target/';
    });
  }

  /// Hosts where [optimize] applies real resize/compress hints — safe to load
  /// grid thumbnails immediately without scroll deferral.
  static bool gridCoverCanSkipDeferral(String optimizedUrl) {
    final uri = Uri.tryParse(optimizedUrl.trim());
    if (uri == null || !uri.hasScheme) return false;
    final host = uri.host.toLowerCase();
    return host.contains('imgix.net') ||
        host.contains('wp.com') ||
        host.contains('simplecastcdn.com') ||
        host.contains('ichef.bbci.co.uk') ||
        host.contains('omnycontent.com');
  }

  static Map<String, String> _sizeParamsForPreset(NetworkImagePreset preset) {
    switch (preset) {
      case NetworkImagePreset.mini:
        return {'w': '200', 'h': '200'};
      case NetworkImagePreset.thumb:
        return {'w': '360', 'h': '360'};
      case NetworkImagePreset.player:
        return {'w': '900', 'h': '900'};
    }
  }

  static Uri _withQuery(Uri uri, Map<String, String> extras) {
    final query = Map<String, String>.from(uri.queryParameters);
    query.addAll(extras);
    return uri.replace(queryParameters: query);
  }
}
