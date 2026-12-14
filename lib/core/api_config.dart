class ApiConfig {
  static const String baseUrl = 'https://162.35.25.82/api/v1';

  static String get loginUrl => '$baseUrl/auth/login';
  static String get registerUrl => '$baseUrl/usuarios';
  static String get profileUrl => '$baseUrl/usuarios/perfil';
  static String get deleteAccountUrl => '$baseUrl/usuarios/cuenta';
  static String get servicesUrl => '$baseUrl/services';
  static String serviceDoctorsUrl(String serviceId) =>
      '$baseUrl/services/$serviceId/doctors';
  static String get adminUsersUrl => '$baseUrl/admin/users';
  static String get appointmentsTokensUrl => '$baseUrl/appointments/tokens';
  static String cancelTokenUrl(String tokenId) =>
      '$baseUrl/appointments/tokens/$tokenId/cancel';
  static String alertTokenUrl(String tokenId) =>
      '$baseUrl/appointments/tokens/$tokenId/alert';
  static String get mySanctionStatusUrl =>
      '$baseUrl/appointments/sanctions/my-status';
  static String submitAppealUrl(String sanctionId) =>
      '$baseUrl/appointments/sanctions/$sanctionId/appeals';
  static String get queueStatusUrl => '$baseUrl/appointments/queue-status';
}
