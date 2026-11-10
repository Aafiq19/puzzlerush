/// Our FastAPI base URL. Override with `--dart-define=BACKEND_URL=...`.
/// Android emulator uses `http://10.0.2.2:8000` to reach the host machine.
const backendBaseUrl = String.fromEnvironment(
  'BACKEND_URL',
  defaultValue: 'http://127.0.0.1:8000',
);

const appVersion = '1.0.0+1';
