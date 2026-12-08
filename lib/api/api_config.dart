/// Alamat backend API (notification_api).
///
/// - Emulator Android : http://10.0.2.2:5000/api   (10.0.2.2 = "localhost" milik laptop)
/// - HP fisik (WiFi)  : `http://10.203.212.195:5000/api`  (lihat IP yang dicetak saat `python app.py`)
///
/// Bisa diganti tanpa mengubah kode:
///   flutter run --dart-define=API_BASE_URL=https://relay-causation-snowless.ngrok-free.dev
class ApiConfig {
  ApiConfig._();
 
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000/api',
  );
 
  /// Batas waktu menunggu respons server.
  static const Duration timeout = Duration(seconds: 15);
}

