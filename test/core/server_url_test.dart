import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/network/server_url.dart';

void main() {
  const lan = 'http://192.168.1.9:4000/api/v1';

  test('a loopback link moves onto the server the app talks to, keeping path and query', () {
    final url = Uri.parse('http://127.0.0.1:4000/api/v1/pay/abc?t=123.sig');
    expect(
      onApiServer(url, apiBase: lan).toString(),
      'http://192.168.1.9:4000/api/v1/pay/abc?t=123.sig',
    );
    expect(
      onApiServer(
        Uri.parse('http://localhost:4000/x'),
        apiBase: 'https://api.sahajpathai.com/api/v1',
      ).toString(),
      'https://api.sahajpathai.com/x',
    );
  });

  test('real domains and S3 links are untouched', () {
    for (final u in [
      'https://api.sahajpathai.com/api/v1/pay/abc?t=1',
      'https://bucket.s3.ap-south-1.amazonaws.com/a.pdf?X-Amz-Signature=1',
    ]) {
      expect(onApiServer(Uri.parse(u), apiBase: lan).toString(), u);
    }
  });

  test(
    'nothing changes when the app itself uses a loopback server (adb reverse)',
    () {
      final url = Uri.parse('http://127.0.0.1:4000/api/v1/pay/abc');
      expect(onApiServer(url, apiBase: 'http://127.0.0.1:4000/api/v1'), url);
    },
  );
}
