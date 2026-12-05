/// Build-time configuration. Pass values with `--dart-define`, never hard-code secrets here.
/// The app holds NO provider API keys; all AI and storage credentials live on the backend.
abstract final class AppConfig {
  /// Development backend reached through USB: `adb reverse tcp:4000 tcp:4000` maps the phone's
  /// (or emulator's) port 4000 to the PC, so this works on any Wi-Fi, including office networks
  /// that block devices from talking to each other. `run_dev.ps1` sets that up and runs the app.
  /// Over Wi-Fi instead: `--dart-define=API_BASE_URL=http://<PC IP>:4000/api/v1`.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    // defaultValue: 'https://api.sahajpathai.com/api/v1',
        // defaultValue: 'http://127.0.0.1:4000/api/v1',
                defaultValue: 'http://192.168.1.9:4000/api/v1',


  );

  /// Demo data mode. When true, every repository is an in-memory mock with the demo family
  /// (Neha, Aarav, Anya) so the whole designed flow can be walked without a backend.
  ///
  /// Defaults to false: sign-in, child profiles and the Learn tab use the real backend
  /// (OTP by SMS through MSG91 or the dev SMS log). Screens whose backend modules are not built yet
  /// still show demo data. Walk the full designed flow offline with `--dart-define=USE_MOCK_DATA=true`.
  static const useMockData = bool.fromEnvironment(
    'USE_MOCK_DATA',
    defaultValue: false,
  );

  /// Version of the parent consent text shown in onboarding; stored with the consent record.
  static const consentVersion = '2026-11-v1';
}
