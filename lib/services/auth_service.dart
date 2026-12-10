import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api_config.dart';

class AuthResult {
  final bool success;
  final String message;
  final Map<String, dynamic>? data;

  const AuthResult({
    required this.success,
    required this.message,
    this.data,
  });
}

class AuthService {
  static String? accessToken;

  static bool get isAuthenticated =>
      accessToken != null && accessToken!.trim().isNotEmpty;

  static Map<String, String> authHeaders({bool includeContentType = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (includeContentType) {
      headers['Content-Type'] = 'application/json';
    }
    if (isAuthenticated) {
      headers['Authorization'] = 'Bearer ${accessToken!.trim()}';
    }
    return headers;
  }

  static void logout() {
    accessToken = null;
  }

  static String? _extractToken(Map<String, dynamic>? map) {
    if (map == null) return null;
    final token = (map['access_token'] ?? map['token'])?.toString().trim();
    if (token == null || token.isEmpty) return null;
    return token;
  }

  static Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse(ApiConfig.loginUrl),
            headers: authHeaders(),
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (decoded is Map<String, dynamic>) {
          final token = _extractToken(decoded);
          if (token != null) {
            accessToken = token;
          }
          return AuthResult(
            success: true,
            message: 'Inicio de sesión exitoso.',
            data: decoded,
          );
        }
        return const AuthResult(
          success: true,
          message: 'Inicio de sesión exitoso.',
        );
      }

      return AuthResult(
        success: false,
        message: _extractErrorMessage(decoded, 'Credenciales incorrectas.'),
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message:
            'No se pudo conectar con el servidor. Verifica que el backend esté activo.',
      );
    }
  }

  static Future<AuthResult> register({
    required String firstName,
    required String lastName,
    required String identityCard,
    required String birthDate,
    required String phone,
    required String email,
    required String password,
    required String androidId,
  }) async {
    try {
      final String formattedBirthDate = _toIsoDate(birthDate.trim());

      final response = await http
          .post(
            Uri.parse(ApiConfig.registerUrl),
            headers: authHeaders(),
            body: jsonEncode({
              'first_name': firstName.trim(),
              'last_name': lastName.trim(),
              'identity_card': identityCard.trim(),
              'birth_date': formattedBirthDate,
              'phone': phone.trim(),
              'email': email.trim(),
              'password': password,
              'android_id': androidId.trim(),
            }),
          )
          .timeout(const Duration(seconds: 12));

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final Map<String, dynamic>? responseMap =
            decoded is Map<String, dynamic> ? decoded : null;

        final tokenFromRegister = _extractToken(responseMap);
        if (tokenFromRegister != null) {
          accessToken = tokenFromRegister;
        } else {
          final loginResult = await login(
            email: email.trim(),
            password: password,
          );
          if (!loginResult.success) {
            return AuthResult(
              success: true,
              message: 'Cuenta creada. Inicia sesión para continuar.',
              data: responseMap,
            );
          }
        }

        return AuthResult(
          success: true,
          message: 'Cuenta registrada correctamente.',
          data: responseMap,
        );
      }

      return AuthResult(
        success: false,
        message:
            _extractErrorMessage(decoded, 'No se pudo completar el registro.'),
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message:
            'No se pudo conectar con el servidor. Verifica que el backend esté activo.',
      );
    }
  }

  /// Convierte DD/MM/YYYY o DD-MM-YYYY a YYYY-MM-DD si aún no está en formato ISO
  static String _toIsoDate(String raw) {
    final normalized = raw.replaceAll('/', '-');
    final parts = normalized.split('-');
    if (parts.length == 3 && parts[0].length == 2 && parts[2].length == 4) {
      return '${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}';
    }
    return normalized;
  }

  static String _extractErrorMessage(dynamic body, String fallback) {
    if (body is Map<String, dynamic>) {
      final detail = body['detail'];
      if (detail is String && detail.isNotEmpty) {
        return detail;
      }
      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map<String, dynamic> && first['msg'] != null) {
          return first['msg'].toString();
        }
      }
      if (body['message'] is String) {
        return body['message'];
      }
    }
    return fallback;
  }
}