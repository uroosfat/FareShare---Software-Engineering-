/// The one place the backend address lives. Change it here and the whole app follows.
/// Local testing uses the default below. For the phone (APK) build, pass the live address instead:
///   flutter build apk --release --dart-define=API_BASE_URL=https://your-service.onrender.com
const String apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:8000');
const List<String> campuses = ['IBA City Campus', 'IBA Main Campus'];
