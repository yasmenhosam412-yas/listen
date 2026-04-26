enum NetworkImagePreset { thumb, player }

class NetworkImageUrlOptimizer {
  static String optimize(String rawUrl, NetworkImagePreset preset) {
    final url = rawUrl.trim();
    if (url.isEmpty) return url;

    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || !uri.isAbsolute) return url;

    final host = uri.host.toLowerCase();

    // Imgix-backed sources (e.g. megaphone.imgix.net)
    if (host.contains('imgix.net')) {
      return _withQuery(uri, {
        'fit': 'crop',
        'auto': 'format,compress',
        ..._sizeParamsForPreset(preset),
      }).toString();
    }

    // WordPress Photon/Jetpack style endpoints can use width hints.
    if (host.contains('wp.com')) {
      return _withQuery(uri, {
        ..._sizeParamsForPreset(preset),
      }).toString();
    }

    // Most other CDNs in this app do not expose stable resize params.
    // Return unchanged URL so behavior remains safe.
    return url;
  }

  /// Hosts where [optimize] applies real resize/compress hints — safe to load
  /// grid thumbnails immediately without scroll deferral.
  static bool gridCoverCanSkipDeferral(String optimizedUrl) {
    final uri = Uri.tryParse(optimizedUrl.trim());
    if (uri == null || !uri.hasScheme) return false;
    final host = uri.host.toLowerCase();
    return host.contains('imgix.net') || host.contains('wp.com');
  }

  static Map<String, String> _sizeParamsForPreset(NetworkImagePreset preset) {
    switch (preset) {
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
