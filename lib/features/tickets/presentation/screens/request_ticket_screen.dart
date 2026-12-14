import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

// Ajusta estas rutas relativas si tu carpeta core/services está en otra ubicación:
import '../../../../core/api_config.dart';
import '../../../../services/auth_service.dart';

/// Tokens de diseño privados de este archivo.
abstract final class _Palette {
  static const navy = Color(0xFF1E3246);
  static const emerald = Color(0xFF437C68);
  static const bgLight = Color(0xFFF7F9F8);
  static const surface = Color(0xFFFFFFFF);
  static const warning = Color(0xFFB45309);
  static const warningBg = Color(0xFFFFFBEB);
  static const warningBorder = Color(0xFFFCD34D);

  static Color navyA(double alpha) => navy.withValues(alpha: alpha);
}

const double _kSheetRadius = 24;
const double _kRadius = 14;

enum _Shift {
  morning('MAÑANA', 'Turno Mañana', Icons.wb_twilight_rounded),
  afternoon('TARDE', 'Turno Tarde', Icons.wb_sunny_rounded);

  const _Shift(this.apiValue, this.label, this.icon);
  final String apiValue;
  final String label;
  final IconData icon;
}

class _SpecialtyOption {
  const _SpecialtyOption({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;
}

class _DoctorOption {
  const _DoctorOption({
    required this.id,
    required this.name,
    required this.scheduleId,
    required this.turno,
    required this.targetDate,
    this.specialtyId,
    this.specialtyName,
    this.room,
    this.timeRange,
    this.freeTokens = 0,
    this.waitingTickets = 0,
  });

  final String id;
  final String name;
  final String scheduleId;
  final String turno;
  final String targetDate;
  final String? specialtyId;
  final String? specialtyName;
  final String? room;
  final String? timeRange;
  final int freeTokens;
  final int waitingTickets;

  String get selectionKey => '$id::$scheduleId';
}

class RequestTicketModal extends StatefulWidget {
  final Function(Map<String, dynamic>) onTicketCreated;
  final List<Map<String, dynamic>> activeTickets;

  const RequestTicketModal({
    super.key,
    required this.onTicketCreated,
    required this.activeTickets,
  });

  static Future<void> show(
    BuildContext context, {
    required Function(Map<String, dynamic>) onTicketCreated,
    required List<Map<String, dynamic>> activeTickets,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: false,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => RequestTicketModal(
        onTicketCreated: onTicketCreated,
        activeTickets: activeTickets,
      ),
    );
  }

  @override
  State<RequestTicketModal> createState() => _RequestTicketModalState();
}

class _RequestTicketModalState extends State<RequestTicketModal> {
  static String get _servicesUrl => '${ApiConfig.baseUrl}/services';
  static String get _availabilityByServiceUrl =>
      '${ApiConfig.baseUrl}/doctors/schedules/availability/by-service';
  static String get _reserveTokenUrl =>
      '${ApiConfig.baseUrl}/appointments/tokens';

  static const List<String> _monthNames = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  static const List<String> _weekdayShort = [
    'Lun',
    'Mar',
    'Mié',
    'Jue',
    'Vie',
    'Sáb',
    'Dom',
  ];

  List<_SpecialtyOption> _specialties = const [];
  List<_DoctorOption> _availableDoctors = const [];

  _SpecialtyOption? _selectedSpecialty;
  _Shift _shift = _Shift.morning;
  late DateTime _selectedDate;
  _DoctorOption? _selectedDoctor;

  bool _isLoadingCatalog = true;
  bool _isLoadingDoctors = false;
  String? _catalogError;
  String? _availabilityError;
  bool _isSubmitting = false;

  String? _warningMessage;
  Timer? _warningTimer;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _loadServicesFromDatabase();
  }

  @override
  void dispose() {
    _warningTimer?.cancel();
    super.dispose();
  }

  String _formatDateYyyyMmDd(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  String _formatDateReadable(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final wd = _weekdayShort[d.weekday - 1];
    final base = '$wd ${d.day} ${_monthNames[d.month - 1]} ${d.year}';
    if (d == today) return 'Hoy · $base';
    if (d == tomorrow) return 'Mañana · $base';
    return base;
  }

  String _shortTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final clean = raw.trim().split('T').last.replaceAll('Z', '');
    final parts = clean.split(':');
    if (parts.length < 2) return clean;
    return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
  }

  List<dynamic> _extractList(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      for (final key in ['items', 'data', 'results', 'services', 'doctors']) {
        if (decoded[key] is List) return decoded[key] as List<dynamic>;
      }
    }
    return const [];
  }

  List<_DoctorOption> _parseAvailableDoctors(
    dynamic raw, {
    required String specialtyId,
    required String specialtyName,
    required String fallbackDate,
    required String fallbackTurno,
  }) {
    final options = <_DoctorOption>[];

    for (final doc in _extractList(raw).whereType<Map<String, dynamic>>()) {
      final doctorId =
          (doc['doctor_id'] ?? doc['id'] ?? doc['user_id'] ?? '').toString();
      final doctorName = (doc['doctor_name'] ??
              doc['full_name'] ??
              doc['nombre'] ??
              doc['name'] ??
              '')
          .toString()
          .trim();
      if (doctorId.isEmpty || doctorName.isEmpty) continue;

      final available = doc['available'] != false;
      final rawBlocks = doc['blocks'];

      if (rawBlocks is List && rawBlocks.isNotEmpty) {
        for (final b in rawBlocks.whereType<Map<String, dynamic>>()) {
          final isBlocked = b['is_blocked'] == true;
          final freeTokens = (b['free_tokens'] as num?)?.toInt() ?? 0;
          final scheduleId = (b['schedule_id'] ?? b['id'] ?? '').toString();
          if (isBlocked || freeTokens <= 0 || scheduleId.isEmpty) continue;

          final start = _shortTime(b['start_time']?.toString());
          final end = _shortTime(b['end_time']?.toString());
          final range =
              (start.isNotEmpty && end.isNotEmpty) ? '$start – $end' : null;
          final activeTokens = (b['active_tokens'] as num?)?.toInt() ?? 0;

          options.add(
            _DoctorOption(
              id: doctorId,
              name: doctorName,
              scheduleId: scheduleId,
              turno: (b['turno'] ?? doc['turno'] ?? fallbackTurno).toString(),
              targetDate:
                  (doc['target_date'] ?? fallbackDate).toString(),
              specialtyId: specialtyId,
              specialtyName: specialtyName,
              room: (doc['consultorio'] ?? doc['room'])?.toString(),
              timeRange: range,
              freeTokens: freeTokens,
              waitingTickets: activeTokens,
            ),
          );
        }
      } else if (available) {
        final freeTokens = (doc['free_tokens'] as num?)?.toInt() ?? 0;
        final scheduleId = (doc['schedule_id'] ?? '').toString();
        if (freeTokens > 0 && scheduleId.isNotEmpty) {
          options.add(
            _DoctorOption(
              id: doctorId,
              name: doctorName,
              scheduleId: scheduleId,
              turno: (doc['turno'] ?? fallbackTurno).toString(),
              targetDate:
                  (doc['target_date'] ?? fallbackDate).toString(),
              specialtyId: specialtyId,
              specialtyName: specialtyName,
              room: (doc['consultorio'] ?? doc['room'])?.toString(),
              freeTokens: freeTokens,
            ),
          );
        }
      }
    }

    return options;
  }

  Future<void> _loadServicesFromDatabase() async {
    setState(() {
      _isLoadingCatalog = true;
      _catalogError = null;
    });

    try {
      final response = await http
          .get(
            Uri.parse(_servicesUrl).replace(
              queryParameters: const {'active_only': 'true'},
            ),
            headers: AuthService.authHeaders(),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          _extractApiError(response, 'Error al cargar especialidades'),
        );
      }

      final decoded = response.body.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;

      final parsedSpecialties = <_SpecialtyOption>[];

      for (final item
          in _extractList(decoded).whereType<Map<String, dynamic>>()) {
        if (item['is_active'] == false) continue;
        final id = (item['id'] ?? item['service_id'] ?? '').toString();
        final name = (item['nombre'] ?? item['name'] ?? '').toString();
        if (id.isEmpty || name.isEmpty) continue;

        parsedSpecialties.add(_SpecialtyOption(id: id, name: name));
      }

      if (!mounted) return;

      _SpecialtyOption? initialSpec;
      for (final s in parsedSpecialties) {
        if (!_isTaken(s.name)) {
          initialSpec = s;
          break;
        }
      }

      setState(() {
        _specialties = parsedSpecialties;
        _selectedSpecialty = initialSpec;
        _availableDoctors = const [];
        _selectedDoctor = null;
        _isLoadingCatalog = false;
        _catalogError = null;
      });

      if (initialSpec != null) {
        await _loadAvailableDoctors();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingCatalog = false;
        _catalogError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadAvailableDoctors() async {
    final specialty = _selectedSpecialty;
    if (specialty == null) {
      setState(() {
        _availableDoctors = const [];
        _selectedDoctor = null;
        _availabilityError = null;
      });
      return;
    }

    final targetDate = _formatDateYyyyMmDd(_selectedDate);
    final turno = _shift.apiValue;

    setState(() {
      _isLoadingDoctors = true;
      _availabilityError = null;
      _availableDoctors = const [];
      _selectedDoctor = null;
    });

    try {
      final uri = Uri.parse(_availabilityByServiceUrl).replace(
        queryParameters: {
          'service_id': specialty.id,
          'turno': turno,
          'target_date': targetDate,
        },
      );

      final res = await http
          .get(uri, headers: AuthService.authHeaders())
          .timeout(const Duration(seconds: 12));

      if (!mounted) return;

      if (res.statusCode < 200 || res.statusCode >= 300) {
        setState(() {
          _isLoadingDoctors = false;
          _availabilityError = _extractApiError(
            res,
            'No se pudo consultar la disponibilidad.',
          );
        });
        return;
      }

      final decoded = res.body.isNotEmpty
          ? jsonDecode(utf8.decode(res.bodyBytes))
          : const [];
      final found = _parseAvailableDoctors(
        decoded,
        specialtyId: specialty.id,
        specialtyName: specialty.name,
        fallbackDate: targetDate,
        fallbackTurno: turno,
      );

      setState(() {
        _availableDoctors = found;
        _selectedDoctor = found.firstOrNull;
        _isLoadingDoctors = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingDoctors = false;
        _availabilityError =
            'Error de conexión al consultar médicos disponibles.';
      });
    }
  }

  bool _isTaken(String specialtyName) {
    final name = specialtyName.trim().toLowerCase();
    return widget.activeTickets.any(
      (t) => (t['specialty']?.toString().trim().toLowerCase() ?? '') == name,
    );
  }

  Future<void> _selectSpecialty(_SpecialtyOption specialty) async {
    if (_isTaken(specialty.name)) {
      HapticFeedback.mediumImpact();
      _showWarning(specialty.name);
      return;
    }
    HapticFeedback.selectionClick();
    _dismissWarning();
    setState(() {
      _selectedSpecialty = specialty;
    });
    await _loadAvailableDoctors();
  }

  Future<void> _selectShift(_Shift shift) async {
    if (shift == _shift) return;
    HapticFeedback.selectionClick();
    setState(() => _shift = shift);
    await _loadAvailableDoctors();
  }

  Future<void> _pickDate() async {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _selectedDate.isBefore(today) ? today : _selectedDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
    );

    if (picked != null && mounted) {
      final clean = DateTime(picked.year, picked.month, picked.day);
      if (clean != _selectedDate) {
        setState(() => _selectedDate = clean);
        await _loadAvailableDoctors();
      }
    }
  }

  void _selectDoctor(_DoctorOption doctor) {
    if (_selectedDoctor?.selectionKey == doctor.selectionKey) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedDoctor = doctor);
  }

  void _showWarning(String specialty) {
    _warningTimer?.cancel();
    setState(() {
      _warningMessage = 'Ya posees una ficha médica activa para $specialty.';
    });
    _warningTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() => _warningMessage = null);
    });
  }

  void _dismissWarning() {
    _warningTimer?.cancel();
    if (_warningMessage != null) setState(() => _warningMessage = null);
  }

  String _extractApiError(http.Response response, String fallback) {
    try {
      if (response.body.isEmpty) return '$fallback (${response.statusCode})';
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        if (detail is String && detail.isNotEmpty) return detail;
        if (detail is List && detail.isNotEmpty) {
          final first = detail.first;
          if (first is Map<String, dynamic> && first['msg'] != null) {
            return first['msg'].toString();
          }
        }
        if (decoded['message'] is String &&
            decoded['message'].toString().isNotEmpty) {
          return decoded['message'].toString();
        }
      }
    } catch (_) {}
    return '$fallback (${response.statusCode})';
  }

  Future<void> _confirm() async {
    if (_isSubmitting) return;
    final specialty = _selectedSpecialty;
    final doctor = _selectedDoctor;
    if (specialty == null ||
        doctor == null ||
        doctor.id.isEmpty ||
        doctor.scheduleId.isEmpty) {
      return;
    }
    if (_isTaken(specialty.name)) {
      _showWarning(specialty.name);
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _isSubmitting = true);

    final targetDate = _formatDateYyyyMmDd(_selectedDate);
    final payload = <String, dynamic>{
      'service_id': specialty.id,
      'doctor_id': doctor.id,
      'target_date': targetDate,
      'turno': doctor.turno,
      'schedule_id': doctor.scheduleId,
    };

    Map<String, dynamic> responseData = const <String, dynamic>{};

    try {
      final response = await http
          .post(
            Uri.parse(_reserveTokenUrl),
            headers: AuthService.authHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _extractApiError(response, 'No se pudo reservar la ficha.'),
            ),
            backgroundColor: _Palette.warning,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        if (response.statusCode == 400 || response.statusCode == 409) {
          await _loadAvailableDoctors();
        }
        return;
      }

      if (response.body.isNotEmpty) {
        try {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));
          if (decoded is Map<String, dynamic>) {
            responseData = decoded;
          }
        } catch (_) {}
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudo conectar con el servidor para reservar la ficha.',
          ),
          backgroundColor: _Palette.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final messenger = ScaffoldMessenger.of(context);
    final doctorLabel = responseData['doctor_name']?.toString() ?? doctor.name;

    widget.onTicketCreated({
      'id': responseData['id'] ??
          responseData['token_id'] ??
          DateTime.now().millisecondsSinceEpoch,
      'specialty': responseData['service_name'] ?? specialty.name,
      'doctorId': responseData['doctor_id'] ?? doctor.id,
      'scheduleId': responseData['schedule_id'] ?? doctor.scheduleId,
      'targetDate': responseData['target_date'] ?? targetDate,
      'ticketNumber':
          responseData['token_number'] ?? (doctor.waitingTickets + 1),
      'shift': responseData['turno'] ?? doctor.turno,
      'time': responseData['estimated_time'] ??
          doctor.timeRange ??
          _shift.label,
      'room': responseData['room'] ?? doctor.room ?? 'Por asignar',
      'doctor': doctorLabel,
      'peopleAhead': responseData['tokens_ahead'] ?? doctor.waitingTickets,
      'reagendado': responseData['reagendado'] == true,
      if (responseData['status'] != null) 'status': responseData['status'],
      'alertTurnsBefore': 3,
    });

    Navigator.of(context).pop();

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Ficha para ${specialty.name} ($targetDate) con $doctorLabel confirmada.',
        ),
        backgroundColor: _Palette.emerald,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Future<void> _openSpecialtyPicker() async {
    if (_specialties.isEmpty) return;
    HapticFeedback.selectionClick();

    final picked = await showDialog<_SpecialtyOption>(
      context: context,
      builder: (dialogCtx) {
        final dialogHeight = MediaQuery.sizeOf(dialogCtx).height * 0.56;
        return Dialog(
          backgroundColor: _Palette.surface,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: _Palette.navyA(0.10)),
          ),
          child: SizedBox(
            height: dialogHeight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Seleccionar Especialidad',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: _Palette.navy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_specialties.length} especialidades registradas',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: _Palette.navyA(0.60),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: _Palette.navyA(0.70),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: _Palette.navyA(0.08)),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    itemCount: _specialties.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (_, index) {
                      final specialty = _specialties[index];
                      final taken = _isTaken(specialty.name);
                      final isSelected =
                          !taken && _selectedSpecialty?.id == specialty.id;

                      return Material(
                        color: isSelected
                            ? _Palette.emerald.withValues(alpha: 0.10)
                            : (taken
                                ? _Palette.bgLight.withValues(alpha: 0.70)
                                : Colors.transparent),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(dialogCtx).pop(specialty),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? _Palette.emerald
                                    : _Palette.navyA(0.07),
                                width: isSelected ? 1.3 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    specialty.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: taken
                                          ? _Palette.navyA(0.45)
                                          : (isSelected
                                              ? _Palette.emerald
                                              : _Palette.navy),
                                    ),
                                  ),
                                ),
                                if (taken)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _Palette.warningBg,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: _Palette.warningBorder,
                                      ),
                                    ),
                                    child: const Text(
                                      'Ficha activa',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: _Palette.warning,
                                      ),
                                    ),
                                  )
                                else if (isSelected)
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 19,
                                    color: _Palette.emerald,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (picked != null && mounted) {
      await _selectSpecialty(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    final specialty = _selectedSpecialty;
    final doctors = _availableDoctors;
    final canConfirm = !_isLoadingCatalog &&
        !_isLoadingDoctors &&
        specialty != null &&
        !_isTaken(specialty.name) &&
        _selectedDoctor != null;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: _Palette.surface,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(_kSheetRadius)),
        border: Border(top: BorderSide(color: _Palette.navyA(0.10))),
        boxShadow: [
          BoxShadow(
            color: _Palette.navyA(0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _Palette.navyA(0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
              child: _buildHeader(),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: _isLoadingCatalog
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: _Palette.emerald,
                        ),
                      ),
                    )
                  : _catalogError != null
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _catalogError!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: _Palette.warning,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: _loadServicesFromDatabase,
                                child: const Text('Reintentar'),
                              ),
                            ],
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const _SectionLabel('1. Especialidad'),
                              const SizedBox(height: 10),
                              _buildSpecialtySelector(),
                              _buildWarning(),
                              const SizedBox(height: 20),
                              const _SectionLabel('2. Turno'),
                              const SizedBox(height: 10),
                              _buildShiftRow(),
                              const SizedBox(height: 20),
                              const _SectionLabel('3. Fecha de atención'),
                              const SizedBox(height: 10),
                              _buildDateSelector(),
                              const SizedBox(height: 20),
                              _SectionLabel(
                                '4. Doctores disponibles (${doctors.length})',
                              ),
                              const SizedBox(height: 10),
                              _buildDoctorsList(doctors),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: SizedBox(
                height: 54,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _Palette.navy,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _Palette.navyA(0.20),
                    disabledForegroundColor: Colors.white70,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(_kRadius),
                    ),
                  ),
                  onPressed: (canConfirm && !_isSubmitting) ? _confirm : null,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Confirmar Reserva',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Solicitar Ficha Médica',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: _Palette.navy,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Elige especialidad, turno, fecha y doctor disponible',
                  style: TextStyle(
                    fontSize: 13,
                    color: _Palette.navyA(0.60),
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Cerrar',
          style: IconButton.styleFrom(
            backgroundColor: _Palette.bgLight,
            side: BorderSide(color: _Palette.navyA(0.10)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.close_rounded, color: _Palette.navy, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildSpecialtySelector() {
    final current = _selectedSpecialty;
    final hasSelection = current != null && current.name.isNotEmpty;

    return Material(
      color: _Palette.bgLight,
      borderRadius: BorderRadius.circular(_kRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(_kRadius),
        onTap: _openSpecialtyPicker,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_kRadius),
            border: Border.all(
              color: hasSelection
                  ? _Palette.emerald.withValues(alpha: 0.45)
                  : _Palette.navyA(0.12),
              width: hasSelection ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  hasSelection
                      ? current.name
                      : (_specialties.isEmpty
                          ? 'No hay especialidades registradas'
                          : 'Selecciona una especialidad'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: hasSelection ? FontWeight.w600 : FontWeight.w500,
                    color: hasSelection ? _Palette.navy : _Palette.navyA(0.55),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _Palette.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _Palette.navyA(0.08)),
                ),
                child: const Icon(
                  Icons.unfold_more_rounded,
                  size: 18,
                  color: _Palette.navy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShiftRow() {
    return Row(
      children: [
        for (final shift in _Shift.values) ...[
          if (shift != _Shift.values.first) const SizedBox(width: 10),
          Expanded(
            child: _ChoiceTile(
              label: shift.label,
              icon: shift.icon,
              selected: _shift == shift,
              centered: true,
              onTap: () => _selectShift(shift),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDateSelector() {
    return Material(
      color: _Palette.bgLight,
      borderRadius: BorderRadius.circular(_kRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(_kRadius),
        onTap: _pickDate,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_kRadius),
            border: Border.all(
              color: _Palette.emerald.withValues(alpha: 0.45),
              width: 1.3,
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 19,
                color: _Palette.emerald,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatDateReadable(_selectedDate),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: _Palette.navy,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _formatDateYyyyMmDd(_selectedDate),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _Palette.navyA(0.55),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _Palette.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _Palette.navyA(0.08)),
                ),
                child: const Text(
                  'Cambiar',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _Palette.navy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDoctorsList(List<_DoctorOption> doctors) {
    if (_isLoadingDoctors) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _Palette.bgLight,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _Palette.navyA(0.08)),
        ),
        child: const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: _Palette.emerald,
            ),
          ),
        ),
      );
    }

    if (_availabilityError != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _Palette.warningBg,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _Palette.warningBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _availabilityError!,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _Palette.warning,
                ),
              ),
            ),
            TextButton(
              onPressed: _loadAvailableDoctors,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (doctors.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _Palette.bgLight,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _Palette.navyA(0.08)),
        ),
        child: Text(
          'No hay doctores disponibles para ${_shift.label.toLowerCase()} en la fecha ${_formatDateYyyyMmDd(_selectedDate)}.',
          style: TextStyle(
            fontSize: 13.5,
            color: _Palette.navyA(0.65),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < doctors.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _DoctorOptionCard(
            doctor: doctors[i],
            selected: _selectedDoctor?.selectionKey == doctors[i].selectionKey,
            onTap: () => _selectDoctor(doctors[i]),
          ),
        ],
      ],
    );
  }

  Widget _buildWarning() {
    final message = _warningMessage;
    if (message == null) return const SizedBox.shrink();

    return Padding(
      key: const ValueKey('duplicate_warning_banner'),
      padding: const EdgeInsets.only(top: 12),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: _Palette.warningBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _Palette.warningBorder),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: _Palette.warning,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: _Palette.warning,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _dismissWarning,
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: _Palette.warning,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DoctorOptionCard extends StatelessWidget {
  const _DoctorOptionCard({
    required this.doctor,
    required this.selected,
    required this.onTap,
  });

  final _DoctorOption doctor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (doctor.timeRange != null && doctor.timeRange!.isNotEmpty)
        doctor.timeRange!,
      if (doctor.room != null && doctor.room!.isNotEmpty) doctor.room!,
    ];

    return Material(
      color: selected
          ? _Palette.emerald.withValues(alpha: 0.08)
          : _Palette.bgLight,
      borderRadius: BorderRadius.circular(_kRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(_kRadius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_kRadius),
            border: Border.all(
              color: selected ? _Palette.emerald : _Palette.navyA(0.10),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 20,
                color: selected ? _Palette.emerald : _Palette.navyA(0.45),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctor.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w600,
                        color: selected ? _Palette.emerald : _Palette.navy,
                      ),
                    ),
                    if (subtitleParts.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitleParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: _Palette.navyA(0.65),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? _Palette.emerald.withValues(alpha: 0.14)
                      : _Palette.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected
                        ? _Palette.emerald.withValues(alpha: 0.30)
                        : _Palette.navyA(0.08),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '${doctor.freeTokens}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: selected ? _Palette.emerald : _Palette.navy,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      doctor.freeTokens == 1 ? 'cupo' : 'cupos',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? _Palette.emerald
                            : _Palette.navyA(0.65),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: _Palette.navy,
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.centered = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? _Palette.emerald : _Palette.navy;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        animationDuration: const Duration(milliseconds: 160),
        color: selected
            ? _Palette.emerald.withValues(alpha: 0.10)
            : _Palette.bgLight,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_kRadius),
          side: BorderSide(
            color: selected ? _Palette.emerald : _Palette.navyA(0.12),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                mainAxisAlignment: centered
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: selected ? _Palette.emerald : _Palette.navyA(0.65),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}