import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api_config.dart';
import 'auth_service.dart';

class ServiceItem {
  final String id;
  final String name;

  const ServiceItem({required this.id, required this.name});
}

class DoctorItem {
  final String id;
  final String name;
  final String? serviceId;
  final String room;

  const DoctorItem({
    required this.id,
    required this.name,
    this.serviceId,
    this.room = 'Consultorio asignado',
  });
}

class ReserveTokenResult {
  final bool success;
  final String message;
  final Map<String, dynamic>? data;

  const ReserveTokenResult({
    required this.success,
    required this.message,
    this.data,
  });
}

class AppointmentService {
  static Uri _appointmentsSubUri(String subPath) {
    final base = ApiConfig.appointmentsTokensUrl;
    final idx = base.indexOf('/appointments');
    final root =
        idx >= 0 ? base.substring(0, idx + '/appointments'.length) : base;
    final cleanSub = subPath.startsWith('/') ? subPath : '/$subPath';
    return Uri.parse('$root$cleanSub');
  }

  static Future<List<Map<String, dynamic>>> fetchMyTokens() async {
    final token = AuthService.accessToken;
    if (token == null || token.isEmpty) return const [];

    try {
      final response = await http
          .get(
            _appointmentsSubUri('/mi-fichas'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;
      final list = _extractList(decoded, ['tokens', 'fichas', 'items', 'data']);

      return list.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<Map<String, dynamic>?> fetchQueueStatus({
    required String serviceId,
    required String targetDate,
  }) async {
    final token = AuthService.accessToken;
    if (token == null || token.isEmpty || serviceId.isEmpty) return null;

    try {
      final uri = Uri.parse(ApiConfig.queueStatusUrl).replace(
        queryParameters: {
          'service_id': serviceId,
          'target_date': targetDate,
        },
      );

      final response = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static Future<List<ServiceItem>> fetchServices() async {
    final token = AuthService.accessToken;
    if (token == null || token.isEmpty) return const [];

    try {
      final response = await http
          .get(
            Uri.parse(ApiConfig.servicesUrl),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;
      final list = _extractList(decoded, ['services', 'items', 'data']);

      return list
          .whereType<Map<String, dynamic>>()
          .where((item) => item['is_active'] != false)
          .map((item) {
            final id = item['id']?.toString() ?? '';
            final name = (item['name'] ??
                    item['service_name'] ??
                    item['title'] ??
                    '')
                .toString()
                .trim();
            return ServiceItem(id: id, name: name);
          })
          .where((s) => s.id.isNotEmpty && s.name.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<List<DoctorItem>> fetchServiceDoctors(String serviceId) async {
    final token = AuthService.accessToken;
    if (token == null || token.isEmpty || serviceId.isEmpty) return const [];

    try {
      final response = await http
          .get(
            Uri.parse(ApiConfig.serviceDoctorsUrl(serviceId)),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;
      final list = _extractList(decoded, ['doctors', 'users', 'items', 'data']);

      return list
          .whereType<Map<String, dynamic>>()
          .where((item) => item['is_active'] != false)
          .map((item) {
            final id = item['id']?.toString() ?? '';
            final firstName = item['first_name']?.toString().trim() ?? '';
            final lastName = item['last_name']?.toString().trim() ?? '';
            final fullName = (item['full_name'] ??
                    item['name'] ??
                    '$firstName$lastName')
                .toString()
                .trim();
            final room = (item['room'] ??
                    item['consultorio'] ??
                    'Consultorio asignado')
                .toString();
            return DoctorItem(
              id: id,
              name: fullName.isEmpty ? 'Médico' : fullName,
              serviceId: serviceId,
              room: room,
            );
          })
          .where((d) => d.id.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static List<dynamic> _extractList(dynamic decoded, List<String> keys) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      for (final key in keys) {
        final value = decoded[key];
        if (value is List) return value;
      }
    }
    return const [];
  }

  static Future<ReserveTokenResult> reserveMedicalToken({
    required String serviceId,
    required String doctorId,
    required String targetDate,
  }) async {
    final token = AuthService.accessToken;
    if (token == null || token.isEmpty) {
      return const ReserveTokenResult(
        success: false,
        message: 'Debes iniciar sesión para solicitar una ficha.',
      );
    }

    try {
      final response = await http
          .post(
            Uri.parse(ApiConfig.appointmentsTokensUrl),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'service_id': serviceId,
              'doctor_id': doctorId,
              'target_date': targetDate,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ReserveTokenResult(
          success: true,
          message: 'Ficha médica reservada con éxito.',
          data: decoded is Map<String, dynamic> ? decoded : null,
        );
      }

      if (response.statusCode == 409) {
        return ReserveTokenResult(
          success: false,
          message: _extractErrorMessage(
            decoded,
            'Ya tienes una ficha activa para esta especialidad hoy. Puedes cancelarla desde la pantalla principal.',
          ),
        );
      }

      return ReserveTokenResult(
        success: false,
        message: _extractErrorMessage(
          decoded,
          'No se pudo reservar la ficha (${response.statusCode}).',
        ),
      );
    } catch (_) {
      return const ReserveTokenResult(
        success: false,
        message:
            'No se pudo conectar con el servidor. Verifica que el backend esté activo.',
      );
    }
  }

  static Future<ReserveTokenResult> cancelMedicalToken(String tokenId) async {
    final token = AuthService.accessToken;
    if (token == null || token.isEmpty) {
      return const ReserveTokenResult(
        success: false,
        message: 'Debes iniciar sesión para cancelar una ficha.',
      );
    }

    try {
      final response = await http
          .post(
            Uri.parse(ApiConfig.cancelTokenUrl(tokenId)),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 12));

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ReserveTokenResult(
          success: true,
          message: 'Ficha cancelada correctamente.',
          data: decoded is Map<String, dynamic> ? decoded : null,
        );
      }

      return ReserveTokenResult(
        success: false,
        message: _extractErrorMessage(
          decoded,
          'No se pudo cancelar la ficha (${response.statusCode}).',
        ),
      );
    } catch (_) {
      return const ReserveTokenResult(
        success: false,
        message:
            'No se pudo conectar con el servidor. Verifica que el backend esté activo.',
      );
    }
  }

  static Future<ReserveTokenResult> configureProximityAlert({
    required String tokenId,
    required int threshold,
  }) async {
    final token = AuthService.accessToken;
    if (token == null || token.isEmpty) {
      return const ReserveTokenResult(
        success: false,
        message: 'Debes iniciar sesión para configurar la alerta.',
      );
    }

    try {
      final response = await http
          .put(
            Uri.parse(ApiConfig.alertTokenUrl(tokenId)),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'threshold_tokens': threshold}),
          )
          .timeout(const Duration(seconds: 12));

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ReserveTokenResult(
          success: true,
          message: 'Alerta configurada.',
          data: decoded is Map<String, dynamic> ? decoded : null,
        );
      }

      return ReserveTokenResult(
        success: false,
        message: _extractErrorMessage(
          decoded,
          'No se pudo configurar la alerta (${response.statusCode}).',
        ),
      );
    } catch (_) {
      return const ReserveTokenResult(
        success: false,
        message:
            'No se pudo conectar con el servidor. Verifica que el backend esté activo.',
      );
    }
  }

  static Future<ReserveTokenResult> getMySanctionStatus() async {
    final token = AuthService.accessToken;
    if (token == null || token.isEmpty) {
      return const ReserveTokenResult(
        success: false,
        message: 'Debes iniciar sesión.',
      );
    }

    try {
      final response = await http
          .get(
            Uri.parse(ApiConfig.mySanctionStatusUrl),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 12));

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ReserveTokenResult(
          success: true,
          message: 'Estado obtenido.',
          data: decoded is Map<String, dynamic> ? decoded : null,
        );
      }

      return ReserveTokenResult(
        success: false,
        message: _extractErrorMessage(
          decoded,
          'No se pudo obtener el estado de sanción (${response.statusCode}).',
        ),
      );
    } catch (_) {
      return const ReserveTokenResult(
        success: false,
        message:
            'No se pudo conectar con el servidor. Verifica que el backend esté activo.',
      );
    }
  }

  static Future<ReserveTokenResult> submitSanctionAppeal({
    required String sanctionId,
    required String motivo,
    List<int>? fileBytes,
    String fileName = 'evidencia.jpg',
  }) async {
    final token = AuthService.accessToken;
    if (token == null || token.isEmpty) {
      return const ReserveTokenResult(
        success: false,
        message: 'Debes iniciar sesión para enviar una impugnación.',
      );
    }
    if (sanctionId.trim().isEmpty) {
      return const ReserveTokenResult(
        success: false,
        message: 'No se encontró una sanción activa para impugnar.',
      );
    }

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConfig.submitAppealUrl(sanctionId.trim())),
      );
      request.headers['Accept'] = 'application/json';
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['motivo'] = motivo;

      if (fileBytes != null && fileBytes.isNotEmpty) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            fileBytes,
            filename: fileName,
          ),
        );
      }

      final streamed = await request.send().timeout(const Duration(seconds: 15));
      final response = await http.Response.fromStream(streamed);

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ReserveTokenResult(
          success: true,
          message: decoded is Map<String, dynamic> && decoded['message'] != null
              ? decoded['message'].toString()
              : 'Impugnación enviada correctamente.',
          data: decoded is Map<String, dynamic> ? decoded : null,
        );
      }

      return ReserveTokenResult(
        success: false,
        message: _extractErrorMessage(
          decoded,
          'No se pudo enviar la impugnación (${response.statusCode}).',
        ),
      );
    } catch (_) {
      return const ReserveTokenResult(
        success: false,
        message:
            'No se pudo conectar con el servidor. Verifica que el backend esté activo.',
      );
    }
  }

  static String _extractErrorMessage(dynamic decoded, String fallback) {
    if (decoded is Map<String, dynamic>) {
      final detail = decoded['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        return detail;
      }
      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map<String, dynamic> && first['msg'] != null) {
          return first['msg'].toString();
        }
      }
      if (decoded['message'] is String &&
          (decoded['message'] as String).trim().isNotEmpty) {
        return decoded['message'] as String;
      }
    }
    return fallback;
  }
}