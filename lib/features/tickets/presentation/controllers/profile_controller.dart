import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
// Ajusta estas rutas según tu carpeta core / auth:
import '../../../../core/api_config.dart';
import '../../../../services/auth_service.dart';

class ProfileController {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController ciController = TextEditingController();

  String initialEmail = '';
  String initialPhone = '';
  String? birthDate;

  bool isLoading = true;
  bool isSaving = false;
  bool isEditing = false;
  String? loadError;

  Map<String, String> _authHeaders() {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final token = AuthService.accessToken;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<void> fetchProfile() async {
    isLoading = true;
    loadError = null;

    if (AuthService.accessToken == null || AuthService.accessToken!.isEmpty) {
      loadError = 'No hay una sesión activa. Inicia sesión nuevamente.';
      isLoading = false;
      return;
    }

    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/usuarios/perfil'),
            headers: _authHeaders(),
          )
          .timeout(const Duration(seconds: 12));

      final Map<String, dynamic> data = _decodeMap(response.bodyBytes);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final email = data['email']?.toString() ?? '';
        final phone = data['phone']?.toString() ?? '';
        nameController.text = data['first_name']?.toString() ?? '';
        lastNameController.text = data['last_name']?.toString() ?? '';
        ciController.text = data['identity_card']?.toString() ?? '';
        emailController.text = email;
        phoneController.text = phone;
        initialEmail = email.trim();
        initialPhone = phone.trim();
        birthDate = data['birth_date']?.toString();
        isLoading = false;
        return;
      }

      loadError = extractErrorMessage(data, 'No se pudo cargar el perfil.');
      isLoading = false;
    } catch (_) {
      loadError =
          'No se pudo conectar con el servidor. Verifica que el backend esté activo.';
      isLoading = false;
    }
  }

  Future<({bool ok, String message, bool unchanged})> saveContactProfile() async {
    final nextEmail = emailController.text.trim();
    final nextPhone = phoneController.text.trim();

    if (nextEmail == initialEmail && nextPhone == initialPhone) {
      isEditing = false;
      return (
        ok: true,
        message: 'No realizaste cambios en correo o teléfono.',
        unchanged: true,
      );
    }

    isSaving = true;
    try {
      final response = await http
          .put(
            Uri.parse('${ApiConfig.baseUrl}/usuarios/perfil'),
            headers: _authHeaders(),
            body: jsonEncode({'email': nextEmail, 'phone': nextPhone}),
          )
          .timeout(const Duration(seconds: 12));

      final Map<String, dynamic> data = _decodeMap(response.bodyBytes);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final updatedEmail = data['email']?.toString().trim() ?? nextEmail;
        final updatedPhone = data['phone']?.toString().trim() ?? nextPhone;
        emailController.text = updatedEmail;
        phoneController.text = updatedPhone;
        initialEmail = updatedEmail;
        initialPhone = updatedPhone;
        isEditing = false;

        return (
          ok: true,
          message:
              data['message']?.toString() ?? 'Perfil actualizado correctamente.',
          unchanged: false,
        );
      }

      final fallback = response.statusCode == 403
          ? 'Acción denegada (403). Solo puedes actualizar correo o teléfono una vez cada 24 horas.'
          : 'No se pudo actualizar el perfil.';
      final msg = extractErrorMessage(data, fallback);

      return (
        ok: false,
        message: response.statusCode == 403 && msg == 'Forbidden'
            ? 'Acción denegada (403): espera 24 horas entre actualizaciones de correo o teléfono.'
            : msg,
        unchanged: false,
      );
    } catch (_) {
      return (
        ok: false,
        message: 'Error de conexión al actualizar el perfil.',
        unchanged: false,
      );
    } finally {
      isSaving = false;
    }
  }

  Future<({bool deleted, String message})> deleteAccount(String password) async {
    try {
      final request = http.Request(
        'DELETE',
        Uri.parse('${ApiConfig.baseUrl}/usuarios/cuenta'),
      );
      request.headers.addAll(_authHeaders());
      request.body = jsonEncode({'password': password});

      final streamed = await request.send().timeout(const Duration(seconds: 12));
      final response = await http.Response.fromStream(streamed);
      final Map<String, dynamic> data = _decodeMap(response.bodyBytes);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        AuthService.accessToken = null;
        return (
          deleted: true,
          message:
              data['message']?.toString() ?? 'Cuenta eliminada correctamente.',
        );
      }

      return (
        deleted: false,
        message: extractErrorMessage(data, 'No se pudo eliminar la cuenta.'),
      );
    } catch (_) {
      return (
        deleted: false,
        message: 'Error de conexión al intentar eliminar la cuenta.',
      );
    }
  }

  Map<String, dynamic> _decodeMap(List<int> bytes) {
    if (bytes.isEmpty) return {};
    final decoded = jsonDecode(utf8.decode(bytes));
    return decoded is Map<String, dynamic> ? decoded : {};
  }

  String extractErrorMessage(Map<String, dynamic> data, String fallback) {
    final detail = data['detail'];
    if (detail is String && detail.isNotEmpty) return detail;
    if (detail is List && detail.isNotEmpty) {
      final first = detail.first;
      if (first is Map<String, dynamic> && first['msg'] != null) {
        return first['msg'].toString();
      }
    }
    final message = data['message']?.toString();
    if (message != null && message.isNotEmpty) return message;
    return fallback;
  }

  void dispose() {
    nameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    ciController.dispose();
  }
}