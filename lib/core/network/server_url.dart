import 'package:sahajpath_app/core/config/app_config.dart';

const _loopback = {'127.0.0.1', 'localhost', '::1', '[::1]'};

/// Links our backend builds for the phone to open (payment checkout page, report PDF) carry the
/// server's own address (`PUBLIC_API_BASE_URL`). On a development PC that is often
/// `127.0.0.1`, which on the phone means the phone itself, so the page fails with
/// ERR_CONNECTION_REFUSED. A loopback link is moved onto the server this app already talks to
/// ([apiBase], default [AppConfig.apiBaseUrl]); every other link (a real domain, S3) is kept.
Uri onApiServer(Uri url, {String? apiBase}) {
  if (!_loopback.contains(url.host)) return url;
  final api = Uri.tryParse(apiBase ?? AppConfig.apiBaseUrl);
  if (api == null || api.host.isEmpty || _loopback.contains(api.host)) {
    return url;
  }
  return url.replace(scheme: api.scheme, host: api.host, port: api.port);
}
