import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../../../core/api_config.dart';
import '../../../../services/appointment_service.dart';
import '../../../../services/auth_service.dart';
import 'profile_screen.dart';
import 'request_ticket_screen.dart';
import '../widgets/active_ticket_card.dart';
import '../widgets/adjust_alert_dialog.dart';
import '../widgets/recent_history_section.dart';
import '../widgets/sanction_modal.dart';
import '../widgets/ticket_palette.dart';
import '../widgets/ticket_visual_helpers.dart';

Route<T> _slideFromRightRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(curved),
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.4, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class TicketListScreen extends StatefulWidget {
  const TicketListScreen({super.key});

  @override
  State<TicketListScreen> createState() => _TicketListScreenState();
}

class _TicketListScreenState extends State<TicketListScreen> {
  static const _callRefreshInterval = Duration(seconds: 8);
  static const _callSound = MethodChannel('mificha/ticket_call');

  bool _hasActiveSanction = false;
  String? _activeSanctionId;
  String _sanctionUntil = '29/09/2026 10:30 AM';
  bool _isLoadingTokens = false;
  bool _isShowingCall = false;
  bool _isForeground = true;
  late final AppLifecycleListener _lifecycle;
  Timer? _callTimer;
  Future<void>? _tokenRefresh;
  int _ticketRevision = 0;
  final Set<String> _announcedCalls = {};

  final Map<String, String> _serviceNamesById = {};
  final Map<String, String> _specialtyByDoctorId = {};
  final List<Map<String, dynamic>> _allTokens = [];
  final List<Map<String, dynamic>> _activeTickets = [];

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: _onAppStateChanged);
    _onAppStateChanged(
      WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed,
    );
    _loadSanctionStatus();
    unawaited(_loadMyTokens());
  }

  @override
  void dispose() {
    _callTimer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _onAppStateChanged(AppLifecycleState state) {
    _isForeground = state == AppLifecycleState.resumed;
    if (!_isForeground) {
      _callTimer?.cancel();
      _callTimer = null;
      return;
    }

    _callTimer ??= Timer.periodic(_callRefreshInterval, (_) {
      if (_activeTickets.isNotEmpty) unawaited(_loadMyTokens(silent: true));
    });
    if (_activeTickets.isNotEmpty) unawaited(_loadMyTokens(silent: true));
  }

  Future<void> _playCallSignal() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _callSound.invokeMethod<void>('play');
      } on PlatformException {
        // The visual alert is still available if the sound fails.
      } on MissingPluginException {
        // A native rebuild is needed to enable the Android sound.
      }
    }
    await HapticFeedback.heavyImpact();
  }

  Future<void> _announceCalledTickets(
    List<Map<String, dynamic>> rows,
  ) async {
    if (!_isForeground || _isShowingCall || !AuthService.isAuthenticated) {
      return;
    }
    final calls = rows
        .where((ticket) => isTicketCalled(ticket['estado']))
        .map(_mapApiTokenToCard)
        .where((ticket) {
          final id = ticket['id'] as String;
          return id.isNotEmpty && !_announcedCalls.contains(id);
        })
        .toList();
    if (calls.isEmpty) return;

    _announcedCalls.addAll(calls.map((ticket) => ticket['id'] as String));
    _isShowingCall = true;
    unawaited(_playCallSignal());
    try {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.notifications_active_rounded),
          title: const Text('Es tu turno'),
          content: Text(calls.map((ticket) {
            final room = ticket['room'];
            final location = room == 'Consultorio asignado'
                ? 'Acércate al consultorio asignado.'
                : 'Dirígete a $room.';
            return 'El médico llamó tu ficha ${ticket['ticketNumber']}. '
                '$location';
          }).join('\n\n')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
    } finally {
      _isShowingCall = false;
    }
  }

  Uri _buildApiUri(String path, [Map<String, String>? query]) {
    final base = ApiConfig.appointmentsTokensUrl;
    final idx = base.indexOf('/appointments');
    final apiRoot = idx >= 0 ? base.substring(0, idx) : base;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$apiRoot$cleanPath');
    return query == null || query.isEmpty
        ? uri
        : uri.replace(queryParameters: query);
  }

  Future<String?> _fetchServiceIdFromDoctorSchedule(String doctorId) async {
    final token = AuthService.accessToken;
    if (token == null || token.isEmpty || doctorId.trim().isEmpty) return null;

    try {
      final uri = _buildApiUri('/doctors/schedules/${doctorId.trim()}');
      final response = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          response.body.isEmpty) {
        return null;
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        final sid = decoded['service_id']?.toString().trim();
        if (sid != null && sid.isNotEmpty && sid.toLowerCase() != 'null') {
          return sid;
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _buildSpecialtyMaps(List<Map<String, dynamic>> rows) async {
    final services = await AppointmentService.fetchServices();
    _serviceNamesById
      ..clear()
      ..addEntries(services.map((s) => MapEntry(s.id, s.name)));
debugPrint('SERVICES URL: ${ApiConfig.servicesUrl} | COUNT: ${services.length}');
debugPrint('DOCTOR MAP: $_specialtyByDoctorId');
    final doctorIdsNeeded = <String>{};
    for (final raw in rows) {
      final docId =
          (raw['doctor_id'] ?? raw['doctorId'] ?? '').toString().trim();
      if (docId.isNotEmpty && docId.toLowerCase() != 'null') {
        doctorIdsNeeded.add(docId);
      }
    }

    if (services.isNotEmpty) {
      await Future.wait(
        services.map((srv) async {
          final docs = await AppointmentService.fetchServiceDoctors(srv.id);
          for (final doc in docs) {
            if (doc.id.isNotEmpty && srv.name.isNotEmpty) {
              _specialtyByDoctorId[doc.id] = srv.name;
            }
          }
        }),
      );
    }

    for (final docId in doctorIdsNeeded) {
      if (_specialtyByDoctorId.containsKey(docId)) continue;
      final sid = await _fetchServiceIdFromDoctorSchedule(docId);
      if (sid != null) {
        final srvName = _serviceNamesById[sid];
        if (srvName != null && srvName.isNotEmpty) {
          _specialtyByDoctorId[docId] = srvName;
        }
      }
    }
  }

  String _formatTurno(dynamic rawTurno) {
    final normalized = (rawTurno ?? '').toString().trim().toUpperCase();
    if (normalized.contains('MANANA') || normalized.contains('MAÑANA')) {
      return 'MAÑANA';
    }
    if (normalized.contains('TARDE')) return 'TARDE';
    return normalized.isEmpty ? 'MAÑANA' : normalized;
  }

  String _formatHora(dynamic rawHora, dynamic rawEstimated) {
    final candidate = (rawHora ?? rawEstimated ?? '').toString().trim();
    if (candidate.isEmpty) return 'Por confirmar';
    final parsed = DateTime.tryParse(candidate);
    if (parsed == null) return candidate;
    final local = parsed.toLocal();
    final hour12 = local.hour == 0
        ? 12
        : (local.hour > 12 ? local.hour - 12 : local.hour);
    final hh = hour12.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$hh:$mm $period';
  }

  String _resolveTargetDate(Map<String, dynamic> raw) {
    final direct = (raw['target_date'] ?? '').toString().trim();
    if (direct.length >= 10) return direct.substring(0, 10);

    final dtCandidate = (raw['hora_atencion'] ?? raw['estimated_time'] ?? '')
        .toString()
        .trim();
    final parsed = DateTime.tryParse(dtCandidate);
    final dt = (parsed ?? DateTime.now()).toLocal();
    final yyyy = dt.year.toString().padLeft(4, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }

  String _resolveSpecialtyForRow(Map<String, dynamic> raw, String doctorName) {
    final serviceId =
        (raw['service_id'] ?? raw['serviceId'] ?? '').toString().trim();
    final doctorId =
        (raw['doctor_id'] ?? raw['doctorId'] ?? '').toString().trim();

    final candidates = [
      _serviceNamesById[serviceId],
      _specialtyByDoctorId[doctorId],
      raw['service_name'],
      raw['serviceName'],
      raw['specialty'],
      raw['specialty_name'],
      raw['especialidad'],
    ];

    for (final rawCandidate in candidates) {
      final text = (rawCandidate ?? '').toString().trim();
      if (text.isNotEmpty &&
          text.toLowerCase() != 'null' &&
          text.toLowerCase() != doctorName.toLowerCase()) {
        return text;
      }
    }

    return 'Consulta médica';
  }

  Map<String, dynamic> _mapApiTokenToCard(Map<String, dynamic> raw) {
    final tokenNumber = raw['token_number'] ?? raw['ticket_number'] ?? 0;
    final serviceId =
        (raw['service_id'] ?? raw['serviceId'] ?? '').toString().trim();
    final doctorName =
        (raw['doctor_name'] ?? raw['doctorName'] ?? 'Médico asignado')
            .toString()
            .trim();
    final serviceName = _resolveSpecialtyForRow(raw, doctorName);
    final room = (raw['consultorio'] ?? raw['room'] ?? 'Consultorio asignado')
        .toString()
        .trim();
    final threshold = (raw['threshold_tokens'] as int?) ??
        (raw['umbral_alerta'] as int?) ??
        int.tryParse(
          (raw['threshold_tokens'] ?? raw['umbral_alerta'])?.toString() ?? '',
        ) ??
        0;
    final ahead = (raw['people_ahead'] as int?) ??
        (raw['current_position'] as int?) ??
        0;

    return {
      'id': raw['id']?.toString() ?? '',
      'serviceId': serviceId,
      'doctorId': (raw['doctor_id'] ?? '').toString(),
      'scheduleId': (raw['schedule_id'] ?? '').toString(),
      'targetDate': _resolveTargetDate(raw),
      'specialty': serviceName,
      'doctorName': doctorName.isEmpty ? 'Médico asignado' : doctorName,
      'ticketNumber': tokenNumber,
      'shift': _formatTurno(raw['turno']),
      'time': _formatHora(raw['hora_atencion'], raw['estimated_time']),
      'room': room.isEmpty ? 'Consultorio asignado' : room,
      'peopleAhead': ahead < 0 ? 0 : ahead,
      'alertTurnsBefore': threshold,
      'reagendado': raw['reagendado'] == true,
      'rescheduledAt': raw['rescheduled_at']?.toString(),
      'estado': (raw['estado'] ?? '').toString(),
    };
  }

  bool _isActiveEstado(dynamic estadoRaw) {
    final s = (estadoRaw ?? '').toString().trim().toUpperCase();
    if (s.isEmpty) return true;
    return s != 'CANCELADA' &&
        s != 'CANCELADA_POR_USUARIO' &&
        s != 'CANCELADO' &&
        s != 'ATENDIDA' &&
        s != 'ATENDIDO' &&
        s != 'NO_ATENDIDO' &&
        s != 'EXPIRADA' &&
        s != 'VENCIDA';
  }

  Future<void> _loadMyTokens({bool silent = false}) async {
    if (!AuthService.isAuthenticated) return;
    final pending = _tokenRefresh;
    if (pending != null) {
      if (silent) return;
      await pending;
      if (mounted) await _loadMyTokens();
      return;
    }
    final refresh = _refreshMyTokens(silent: silent);
    _tokenRefresh = refresh;
    try {
      await refresh;
    } finally {
      _tokenRefresh = null;
    }
  }

  Future<void> _refreshMyTokens({required bool silent}) async {
    final session = AuthService.accessToken;
    final revision = _ticketRevision;
    bool isCurrent() =>
        mounted &&
        session == AuthService.accessToken &&
        revision == _ticketRevision;

    if (!silent) setState(() => _isLoadingTokens = true);
    try {
      final rows = await AppointmentService.fetchMyTokens();
      if (!isCurrent() || rows == null) return;
      unawaited(_announceCalledTickets(rows));

      if (!silent) await _buildSpecialtyMaps(rows);
      if (!isCurrent()) return;

      final enrichedRows = rows.map((raw) {
        final doctorName =
            (raw['doctor_name'] ?? raw['doctorName'] ?? 'Médico asignado')
                .toString()
                .trim();
        final resolvedSpecialty = _resolveSpecialtyForRow(raw, doctorName);
        return <String, dynamic>{
          ...raw,
          'service_name': resolvedSpecialty,
          'specialty': resolvedSpecialty,
        };
      }).toList();

      final mapped = enrichedRows
          .where((r) => _isActiveEstado(r['estado']))
          .map(_mapApiTokenToCard)
          .where((m) => (m['id']?.toString() ?? '').isNotEmpty)
          .toList();

      if (silent) {
        final previous = {
          for (final ticket in _activeTickets) ticket['id']: ticket,
        };
        for (final ticket in mapped) {
          final prior = previous[ticket['id']];
          if (prior == null || isTicketCalled(ticket['estado'])) continue;
          ticket['peopleAhead'] = prior['peopleAhead'];
          ticket['estimatedWaitMinutes'] = prior['estimatedWaitMinutes'];
          ticket['alertTurnsBefore'] = prior['alertTurnsBefore'];
        }
      }

      setState(() {
        _allTokens
          ..clear()
          ..addAll(enrichedRows);
        _activeTickets
          ..clear()
          ..addAll(mapped);
      });
      if (!silent) await _refreshQueueForActiveTickets();
    } finally {
      if (!silent && mounted) setState(() => _isLoadingTokens = false);
    }
  }

  Future<void> _refreshQueueForActiveTickets() async {
    if (_activeTickets.isEmpty) return;

    for (final ticket in _activeTickets.toList()) {
      if (isTicketCalled(ticket['estado'])) continue;
      final serviceId = (ticket['serviceId'] ?? '').toString().trim();
      final targetDate = (ticket['targetDate'] ?? '').toString().trim();
      if (serviceId.isEmpty || targetDate.isEmpty) continue;

      final queue = await AppointmentService.fetchQueueStatus(
        serviceId: serviceId,
        targetDate: targetDate,
      );
      if (!mounted || queue == null || !_activeTickets.contains(ticket)) {
        continue;
      }

      final currentServing = (queue['current_serving_number'] as int?) ??
          int.tryParse(queue['current_serving_number']?.toString() ?? '') ??
          0;
      final tokensInLine = (queue['tokens_in_line'] as int?) ??
          int.tryParse(queue['tokens_in_line']?.toString() ?? '') ??
          0;
      final myNumber = (ticket['ticketNumber'] as int?) ??
          int.tryParse(ticket['ticketNumber']?.toString() ?? '') ??
          0;

      int ahead;
      if (currentServing > 0 && myNumber > currentServing) {
        ahead = myNumber - currentServing - 1;
      } else if (myNumber > 1) {
        ahead = myNumber - 1;
      } else {
        ahead = tokensInLine > 0 ? tokensInLine - 1 : 0;
      }

      setState(() {
        ticket['peopleAhead'] = ahead < 0 ? 0 : ahead;
        if (queue['estimated_wait_minutes'] != null) {
          ticket['estimatedWaitMinutes'] = queue['estimated_wait_minutes'];
        }
      });
    }
  }

  Future<void> _loadSanctionStatus() async {
    final result = await AppointmentService.getMySanctionStatus();
    if (!mounted || !result.success || result.data == null) return;
    final data = result.data!;
    final isSanctioned = data['has_active_sanction'] == true ||
        data['is_sanctioned'] == true ||
        data['active'] == true;
    final sanctionId = data['sanction_id']?.toString();
    final until =
        (data['expires_at'] ?? data['sanction_until'] ?? data['until'] ?? '')
            .toString();
    setState(() {
      _hasActiveSanction = isSanctioned;
      _activeSanctionId =
          (sanctionId != null && sanctionId.isNotEmpty) ? sanctionId : null;
      if (until.isNotEmpty) _sanctionUntil = until;
    });
  }

  String get _headerSubtitle {
    if (_isLoadingTokens && _activeTickets.isEmpty) return 'Cargando fichas...';
    final n = _activeTickets.length;
    if (n == 0) return 'No tienes fichas activas';
    if (n == 1) return '1 ficha activa';
    return '$n fichas activas';
  }

  void _openRequestModal() {
    RequestTicketModal.show(
      context,
      activeTickets: _activeTickets,
      onTicketCreated: (ticket) {
        _ticketRevision++;
        setState(() => _activeTickets.add(ticket));
        _loadMyTokens();
      },
    );
  }

  void _openSanctionSection() {
    HapticFeedback.selectionClick();
    SanctionModal.show(
      context,
      hasActiveSanction: _hasActiveSanction,
      sanctionUntil: _sanctionUntil,
      sanctionId: _activeSanctionId,
      onAppealSubmitted: (_) {
        _loadSanctionStatus();
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Solicitud enviada. Será evaluada por el administrador del hospital.',
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: TicketPalette.emerald,
            ),
          );
      },
    );
  }

  void _onFabPressed() {
    if (!_hasActiveSanction) {
      _openRequestModal();
      return;
    }
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Cuenta restringida hasta $_sanctionUntil.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: TicketPalette.dangerText,
        ),
      );
  }

  Future<void> _adjustAlert(Map<String, dynamic> ticket) async {
    final current = (ticket['alertTurnsBefore'] as int?) ?? 0;
    final turns = await showDialog<int>(
      context: context,
      builder: (_) => AdjustAlertDialog(initialTurns: current),
    );
    if (turns == null || !mounted) return;

    final tokenId = ticket['id']?.toString() ?? '';
    if (tokenId.isEmpty) return;

    final result = await AppointmentService.configureProximityAlert(
      tokenId: tokenId,
      threshold: turns,
    );
    if (!mounted) return;

    if (!result.success) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(result.message),
            behavior: SnackBarBehavior.floating,
            backgroundColor: TicketPalette.dangerText,
          ),
        );
      return;
    }

    setState(() => ticket['alertTurnsBefore'] = turns);
    final disabled = turns == 0;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            disabled
                ? 'Notificación desactivada para esta ficha.'
                : 'Alerta actualizada: te avisaremos $turns turnos antes.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: disabled ? TicketPalette.slate : TicketPalette.emerald,
        ),
      );
  }

  Future<void> _cancelTicket(Map<String, dynamic> ticket) async {
    final tokenId = ticket['id']?.toString() ?? '';
    if (tokenId.isEmpty) return;

    HapticFeedback.mediumImpact();
    final result = await AppointmentService.cancelMedicalToken(tokenId);
    if (!mounted) return;

    if (!result.success) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(result.message),
            behavior: SnackBarBehavior.floating,
            backgroundColor: TicketPalette.dangerText,
          ),
        );
      return;
    }

    _ticketRevision++;
    setState(() => _activeTickets.removeWhere((t) => t['id'] == ticket['id']));
    await _loadMyTokens();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            result.message.isNotEmpty
                ? result.message
                : 'Ficha de ${ticket['specialty']} cancelada.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: TicketPalette.emerald,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: TicketPalette.bgLight,
        body: Column(
          children: [
            _HomeHeader(
              subtitle: _headerSubtitle,
              hasActiveSanction: _hasActiveSanction,
              onProfile: () => Navigator.push(
                context,
                _slideFromRightRoute(const ProfileScreen()),
              ),
              onSanction: _openSanctionSection,
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => Future.wait([
                  _loadMyTokens(),
                  _loadSanctionStatus(),
                ]),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 96 + bottomInset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_hasActiveSanction) ...[
                        _SanctionBanner(until: _sanctionUntil),
                        const SizedBox(height: 24),
                      ],
                      _SectionLabel(
                        _activeTickets.length > 1
                            ? 'Fichas activas'
                            : 'Ficha activa',
                      ),
                      const SizedBox(height: 12),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: _activeTickets.isEmpty
                            ? const _EmptyTickets()
                            : Column(
                                children: [
                                  for (final ticket in _activeTickets)
                                    Padding(
                                      key: ValueKey(ticket['id']),
                                      padding: const EdgeInsets.only(bottom: 20),
                                      child: TicketAppear(
                                        child: ActiveTicketCard(
                                          ticket: ticket,
                                          onAdjustAlert: () =>
                                              _adjustAlert(ticket),
                                          onCancel: () => _cancelTicket(ticket),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 16),
                      RecentHistorySection(
                        rawTokens: _allTokens,
                        isActiveEstado: _isActiveEstado,
                        sectionHeader: const _SectionLabel('Historial reciente'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: TicketPalette.emeraldA(0.30),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: FloatingActionButton.extended(
            onPressed: _onFabPressed,
            backgroundColor: _hasActiveSanction
                ? TicketPalette.slate.withValues(alpha: 0.5)
                : TicketPalette.emerald,
            elevation: 0,
            focusElevation: 0,
            hoverElevation: 0,
            highlightElevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            icon: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
            label: const Text(
              'Solicitar ficha',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.subtitle,
    required this.hasActiveSanction,
    required this.onProfile,
    required this.onSanction,
  });

  final String subtitle;
  final bool hasActiveSanction;
  final VoidCallback onProfile;
  final VoidCallback onSanction;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topInset + 16, 20, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [TicketPalette.emeraldA(0.12), TicketPalette.bgLight],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: const Text(
                    'Mis Fichas Médicas',
                    maxLines: 1,
                    style: TextStyle(
                      color: TicketPalette.navy,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: TicketPalette.slate,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                tooltip: 'Mi sanción',
                style: IconButton.styleFrom(
                  backgroundColor: TicketPalette.card,
                  minimumSize: const Size(44, 44),
                  shape: const CircleBorder(),
                  side: BorderSide(
                    color: hasActiveSanction
                        ? TicketPalette.dangerBorder
                        : TicketPalette.navyA(0.10),
                  ),
                ),
                icon: Icon(
                  Icons.gavel_rounded,
                  color: hasActiveSanction
                      ? TicketPalette.danger
                      : TicketPalette.navy,
                  size: 20,
                ),
                onPressed: onSanction,
              ),
              if (hasActiveSanction)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: TicketPalette.danger,
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: TicketPalette.bgLight, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Abrir perfil',
            excludeSemantics: true,
            child: Material(
              color: TicketPalette.navy,
              clipBehavior: Clip.antiAlias,
              shape: const CircleBorder(
                side: BorderSide(color: TicketPalette.emerald, width: 2),
              ),
              child: InkWell(
                onTap: onProfile,
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
        ],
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
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: TicketPalette.slate,
        ),
      ),
    );
  }
}

class _SanctionBanner extends StatelessWidget {
  const _SanctionBanner({required this.until});

  final String until;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: TicketPalette.dangerBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: TicketPalette.dangerBorder),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: TicketPalette.danger,
              size: 26,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cuenta restringida',
                    style: TextStyle(
                      color: TicketPalette.dangerDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Bloqueado por inasistencia hasta $until.',
                    style: const TextStyle(
                      color: TicketPalette.dangerText,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTickets extends StatelessWidget {
  const _EmptyTickets();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: CustomPaint(
        painter: TicketDashedPainter(
          color: TicketPalette.navyA(0.22),
          radius: 24,
        ),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          child: Column(
            children: [
              _EmptyIcon(),
              SizedBox(height: 16),
              Text(
                'No tienes reservas activas',
                style: TextStyle(
                  color: TicketPalette.navy,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Solicita un nuevo turno con el botón inferior',
                textAlign: TextAlign.center,
                style: TextStyle(color: TicketPalette.slate, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyIcon extends StatelessWidget {
  const _EmptyIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: TicketPalette.emeraldA(0.08),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: TicketPalette.emeraldA(0.14),
        ),
        child: const Icon(
          Icons.confirmation_number_outlined,
          color: TicketPalette.emerald,
          size: 26,
        ),
      ),
    );
  }
}
