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

class DoctorAvailabilityBlock {
  final String scheduleId;
  final String turno;
  final String startTime;
  final String endTime;
  final bool isBlocked;
  final int maxTokens;
  final int baseMaxTokens;
  final int extraCapacity;
  final int activeTokens;
  final int freeTokens;

  const DoctorAvailabilityBlock({
    required this.scheduleId,
    required this.turno,
    required this.startTime,
    required this.endTime,
    required this.isBlocked,
    required this.maxTokens,
    required this.baseMaxTokens,
    required this.extraCapacity,
    required this.activeTokens,
    required this.freeTokens,
  });

  factory DoctorAvailabilityBlock.fromJson(Map<String, dynamic> json) {
    return DoctorAvailabilityBlock(
      scheduleId: json['schedule_id']?.toString() ?? '',
      turno: json['turno']?.toString() ?? '',
      startTime: json['start_time']?.toString() ?? '',
      endTime: json['end_time']?.toString() ?? '',
      isBlocked: json['is_blocked'] == true,
      maxTokens: (json['max_tokens'] as num?)?.toInt() ?? 0,
      baseMaxTokens: (json['base_max_tokens'] as num?)?.toInt() ?? 0,
      extraCapacity: (json['extra_capacity'] as num?)?.toInt() ?? 0,
      activeTokens: (json['active_tokens'] as num?)?.toInt() ?? 0,
      freeTokens: (json['free_tokens'] as num?)?.toInt() ?? 0,
    );
  }
}

class AvailableDoctorItem {
  final String doctorId;
  final String doctorName;
  final String serviceId;
  final String targetDate;
  final String turno;
  final bool available;
  final int freeTokens;
  final List<DoctorAvailabilityBlock> blocks;

  const AvailableDoctorItem({
    required this.doctorId,
    required this.doctorName,
    required this.serviceId,
    required this.targetDate,
    required this.turno,
    required this.available,
    required this.freeTokens,
    required this.blocks,
  });

  factory AvailableDoctorItem.fromJson(Map<String, dynamic> json) {
    final rawBlocks = (json['blocks'] as List<dynamic>? ?? const []);
    return AvailableDoctorItem(
      doctorId: json['doctor_id']?.toString() ?? '',
      doctorName: (json['doctor_name']?.toString().trim().isNotEmpty ?? false)
          ? json['doctor_name'].toString().trim()
          : 'Médico',
      serviceId: json['service_id']?.toString() ?? '',
      targetDate: json['target_date']?.toString() ?? '',
      turno: json['turno']?.toString() ?? '',
      available: json['available'] == true,
      freeTokens: (json['free_tokens'] as num?)?.toInt() ?? 0,
      blocks: rawBlocks
          .whereType<Map<String, dynamic>>()
          .map(DoctorAvailabilityBlock.fromJson)
          .toList(),
    );
  }
}

class ReserveTokenResult {
  final bool success;
  final String message;
  final Map<String, dynamic>? data;
  final int? statusCode;

  const ReserveTokenResult({
    required this.success,
    required this.message,
    this.data,
    this.statusCode,
  });

  bool get shouldRefreshAvailability => statusCode == 400 || statusCode == 409;
}

class AppointmentService {
  static Uri _apiV1SubUri(String path, [Map<String, String>? query]) {
    final base = ApiConfig.appointmentsTokensUrl;
    final idx = base.indexOf('/appointments');
    final apiRoot = idx >= 0 ? base.substring(0, idx) : base;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$apiRoot$cleanPath');
    return query == null || query.isEmpty
        ? uri
        : uri.replace(queryParameters: query);
  }

  static Uri _appointmentsSubUri(String subPath) {
    final base = ApiConfig.appointmentsTokensUrl;
    final idx = base.indexOf('/appointments');
    final root =
        idx >= 0 ? base.substring(0, idx + '/appointments'.length) : base;
    final cleanSub = subPath.startsWith('/') ? subPath : '/$subPath';
    return Uri.parse('$root$cleanSub');
  }

  /// Returns null when the current tickets could not be retrieved.
  static Future<List<Map<String, dynamic>>?> fetchMyTokens() async {
    final token = AuthService.accessToken;
    if (token == null || token.isEmpty) return null;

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
        return null;
      }

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;
      final list = _extractList(decoded, ['tokens', 'fichas', 'items', 'data']);

      return list.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return null;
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
                    '$firstName $lastName')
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

  /// Consulta disponibilidad por Especialidad + Turno + Fecha (YYYY-MM-DD).
  static Future<List<AvailableDoctorItem>> fetchAvailableDoctorsByService({
    required String serviceId,
    required String turno,
    required String targetDate,
  }) async {
    final token = AuthService.accessToken;
    if (token == null ||
        token.isEmpty ||
        serviceId.trim().isEmpty ||
        turno.trim().isEmpty ||
        targetDate.trim().isEmpty) {
      return const [];
    }

    try {
      final uri = _apiV1SubUri(
        '/doctors/schedules/availability/by-service',
        {
          'service_id': serviceId.trim(),
          'turno': turno.trim().toUpperCase(),
          'target_date': targetDate.trim(),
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
        return const [];
      }

      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;
      final list = _extractList(decoded, ['doctors', 'items', 'data']);

      return list
          .whereType<Map<String, dynamic>>()
          .map(AvailableDoctorItem.fromJson)
          .where((d) => d.doctorId.isNotEmpty && d.available && d.freeTokens > 0)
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
    String? turno,
    String? scheduleId,
  }) async {
    final token = AuthService.accessToken;
    if (token == null || token.isEmpty) {
      return const ReserveTokenResult(
        success: false,
        message: 'Debes iniciar sesión para solicitar una ficha.',
      );
    }

    try {
      final payload = <String, dynamic>{
        'service_id': serviceId,
        'doctor_id': doctorId,
        'target_date': targetDate,
        if (turno != null && turno.trim().isNotEmpty)
          'turno': turno.trim().toUpperCase(),
        if (scheduleId != null && scheduleId.trim().isNotEmpty)
          'schedule_id': scheduleId.trim(),
      };

      final response = await http
          .post(
            Uri.parse(ApiConfig.appointmentsTokensUrl),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(payload),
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
          statusCode: response.statusCode,
        );
      }

      if (response.statusCode == 409) {
        return ReserveTokenResult(
          success: false,
          statusCode: 409,
          message: _extractErrorMessage(
            decoded,
            'El horario seleccionado ya no está disponible o ya tienes una ficha activa.',
          ),
        );
      }

      if (response.statusCode == 400) {
        return ReserveTokenResult(
          success: false,
          statusCode: 400,
          message: _extractErrorMessage(
            decoded,
            'Se agotaron los cupos disponibles para este horario.',
          ),
        );
      }

      return ReserveTokenResult(
        success: false,
        statusCode: response.statusCode,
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
          statusCode: response.statusCode,
        );
      }

      return ReserveTokenResult(
        success: false,
        statusCode: response.statusCode,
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
          statusCode: response.statusCode,
        );
      }

      return ReserveTokenResult(
        success: false,
        statusCode: response.statusCode,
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
          statusCode: response.statusCode,
        );
      }

      return ReserveTokenResult(
        success: false,
        statusCode: response.statusCode,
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
          statusCode: response.statusCode,
        );
      }

      return ReserveTokenResult(
        success: false,
        statusCode: response.statusCode,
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
