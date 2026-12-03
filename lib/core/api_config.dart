class ApiConfig {
  // Con `adb reverse tcp:8000 tcp:8000` en celular físico por USB usa 127.0.0.1.
  // Si usas emulador Android sin adb reverse, cambia a 'http://10.0.2.2:8000/api/v1'.
  // Si usas celular por Wi-Fi sin cable, usa 'http://TU_IP_LOCAL:8000/api/v1'.
  static const String baseUrl = 'http://127.0.0.1:8000/api/v1';

  static String get loginUrl => '$baseUrl/auth/login';
  static String get registerUrl => '$baseUrl/usuarios';
  static String get profileUrl => '$baseUrl/usuarios/perfil';
}