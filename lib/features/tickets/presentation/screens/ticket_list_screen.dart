import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'request_ticket_screen.dart';
import 'profile_screen.dart';

Route<T> _slideFromRightRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final isReversing = animation.status == AnimationStatus.reverse;

      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutQuart,
        reverseCurve: Curves.easeInQuart,
      );

      final offsetTween = Tween<Offset>(
        begin: Offset(isReversing ? -1.0 : 1.0, 0.0),
        end: Offset.zero,
      );

      final fadeTween = Tween<double>(
        begin: isReversing ? 0.85 : 0.35,
        end: 1.0,
      );

      return SlideTransition(
        position: offsetTween.animate(curved),
        child: FadeTransition(
          opacity: fadeTween.animate(curved),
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
  static const Color _navyPrimary = Color(0xFF1E3246);
  static const Color _navyDeep = Color(0xFF152433);
  static const Color _emeraldMuted = Color(0xFF437C68);
  static const Color _emeraldDeep = Color(0xFF2B5446);
  static const Color _mintSoft = Color(0xFFA7F3D0);
  static const Color _slateText = Color(0xFF64748B);
  static const Color _bgLight = Color(0xFFF7F9F8);
  static const Color _cardFill = Color(0xFFFFFFFF);

  final bool _hasActiveSanction = false;
  final String _sanctionUntil = "29/09/2026 10:30 AM";

  final List<Map<String, dynamic>> _activeTickets = [
    {
      'id': 1,
      'specialty': 'Medicina General',
      'ticketNumber': 14,
      'shift': 'MAÑANA',
      'time': 'Hoy, 08:30 AM',
      'room': 'Consultorio 04',
      'peopleAhead': 3,
      'alertTurnsBefore': 3, // 3 turnos por defecto (0 = desactivado)
    },
  ];

  void _showRequestTicketDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => RequestTicketModal(
        activeTickets: _activeTickets,
        onTicketCreated: (newTicket) {
          setState(() {
            _activeTickets.add(newTicket);
          });
        },
      ),
    );
  }

  void _showAdjustAlertDialog(Map<String, dynamic> ticket) {
    int selectedTurns = ticket['alertTurnsBefore'] ?? 3;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: _cardFill,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: _navyPrimary.withValues(alpha: 0.10)),
              ),
              titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              actionsPadding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _emeraldMuted.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      color: _emeraldMuted,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Ajustar Alerta',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: _navyPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '¿Con cuántos turnos de anticipación deseas recibir la notificación?',
                    style: TextStyle(
                      fontSize: 13,
                      color: _slateText,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...[
                    {'turns': 5, 'label': '5 turnos previos'},
                    {'turns': 3, 'label': '3 turnos previos'},
                    {'turns': 2, 'label': '2 turnos previos'},
                    {'turns': 0, 'label': 'Sin notificación (Desactivar)'},
                  ].map((option) {
                    final int turns = option['turns'] as int;
                    final String label = option['label'] as String;
                    final bool isSelected = selectedTurns == turns;
                    final bool isDisableOption = turns == 0;

                    final Color activeAccent =
                        isDisableOption ? const Color(0xFFDC2626) : _emeraldMuted;
                    final Color activeBg = isDisableOption
                        ? const Color(0xFFFEF2F2)
                        : _emeraldMuted.withValues(alpha: 0.12);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: InkWell(
                        onTap: () {
                          setDialogState(() {
                            if (isSelected && !isDisableOption) {
                              selectedTurns = 0;
                            } else {
                              selectedTurns = turns;
                            }
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? activeBg : _bgLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? activeAccent
                                  : _navyPrimary.withValues(alpha: 0.12),
                              width: isSelected ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                color: isSelected ? activeAccent : _slateText,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected ? activeAccent : _navyPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
              actions: [
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                            maximumSize: const Size.fromHeight(44),
                            padding: EdgeInsets.zero,
                            side: BorderSide(
                              color: _navyPrimary.withValues(alpha: 0.20),
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Cancelar',
                            style: TextStyle(
                              color: _slateText,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() {
                              ticket['alertTurnsBefore'] = selectedTurns;
                            });
                            Navigator.pop(dialogContext);

                            final bool disabled = selectedTurns == 0;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  disabled
                                      ? 'Notificación desactivada para esta ficha.'
                                      : 'Alerta actualizada: te avisaremos $selectedTurns turnos antes.',
                                ),
                                behavior: SnackBarBehavior.floating,
                                backgroundColor:
                                    disabled ? _slateText : _emeraldMuted,
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                            maximumSize: const Size.fromHeight(44),
                            padding: EdgeInsets.zero,
                            backgroundColor: _navyPrimary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Guardar',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _bgLight,
        body: Column(
          children: [
            // Franja superior del sistema respetada sin fondo oscuro encima
            Container(
              width: double.infinity,
              color: _bgLight,
              padding: EdgeInsets.only(
                top: topInset + 10,
                left: 20,
                right: 20,
                bottom: 8,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _navyPrimary,
                      _navyDeep,
                    ],
                  ),
                  borderRadius: BorderRadius.all(Radius.circular(20)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x221E3246),
                      blurRadius: 14,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            _slideFromRightRoute(const ProfileScreen()),
                          );
                        },
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _mintSoft.withValues(alpha: 0.75),
                              width: 1.6,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: Colors.white.withValues(alpha: 0.14),
                            child: const Icon(
                              Icons.person_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Text(
                        'Mis Fichas Médicas',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.notifications_outlined,
                          color: Colors.white,
                          size: 22,
                        ),
                        onPressed: () {},
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_hasActiveSanction) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: Color(0xFFDC2626),
                              size: 26,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Cuenta Restringida',
                                    style: TextStyle(
                                      color: Color(0xFF991B1B),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Bloqueado por inasistencia hasta $_sanctionUntil.',
                                    style: const TextStyle(
                                      color: Color(0xFFB91C1C),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _activeTickets.length > 1
                              ? 'Fichas Activas'
                              : 'Ficha Activa',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: _navyPrimary,
                          ),
                        ),
                        if (_activeTickets.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _emeraldMuted.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _emeraldMuted.withValues(alpha: 0.28),
                              ),
                            ),
                            child: Text(
                              '${_activeTickets.length} Activa(s)',
                              style: const TextStyle(
                                color: _emeraldDeep,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    if (_activeTickets.isNotEmpty)
                      Column(
                        children: _activeTickets.map((ticket) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: _buildActiveTicketCard(ticket),
                          );
                        }).toList(),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 32,
                          horizontal: 20,
                        ),
                        decoration: BoxDecoration(
                          color: _cardFill,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _navyPrimary.withValues(alpha: 0.10),
                          ),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.confirmation_number_outlined,
                              color: _emeraldMuted,
                              size: 38,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'No tienes reservas activas',
                              style: TextStyle(
                                color: _navyPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Solicita un nuevo turno presionando el botón inferior',
                              style: TextStyle(color: _slateText, fontSize: 12),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 14),

                    const Text(
                      'Historial Reciente',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _navyPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),

                    _buildHistoryCard(
                      specialty: 'Pediatría',
                      date: '10 Sep 2026',
                      doctor: 'Dra. María Ugarte',
                      status: 'Atendido',
                    ),
                    const SizedBox(height: 10),
                    _buildHistoryCard(
                      specialty: 'Odontología',
                      date: '28 Ago 2026',
                      doctor: 'Dr. Lucas Silva',
                      status: 'Atendido',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        floatingActionButton: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: _emeraldMuted.withValues(alpha: 0.30),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: FloatingActionButton.extended(
            onPressed: _hasActiveSanction ? null : _showRequestTicketDialog,
            backgroundColor: _hasActiveSanction
                ? _slateText.withValues(alpha: 0.5)
                : _emeraldMuted,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            icon: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
            label: const Text(
              'Solicitar Ficha',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveTicketCard(Map<String, dynamic> ticket) {
    final int turnsAlert = ticket['alertTurnsBefore'] ?? 0;
    final bool isAlertActive = turnsAlert > 0;

    return Container(
      decoration: BoxDecoration(
        color: _emeraldMuted,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _emeraldMuted.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.20),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      ticket['shift'] == 'MAÑANA'
                          ? Icons.wb_twilight_rounded
                          : Icons.wb_sunny_rounded,
                      color: _mintSoft,
                      size: 15,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'TURNO ${ticket['shift']}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),

              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _showAdjustAlertDialog(ticket),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isAlertActive
                          ? Colors.white.withValues(alpha: 0.22)
                          : Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isAlertActive
                              ? Icons.notifications_active_rounded
                              : Icons.notifications_off_rounded,
                          color: isAlertActive ? _mintSoft : Colors.white70,
                          size: 17,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isAlertActive
                              ? 'Alerta ($turnsAlert)'
                              : 'Sin Alerta',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'N° ${ticket['ticketNumber']}',
                style: const TextStyle(
                  color: _mintSoft,
                  fontSize: 29,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  ticket['specialty'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19.5,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: Colors.white.withValues(alpha: 0.20)),
          const SizedBox(height: 14),
          Row(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    color: Colors.white.withValues(alpha: 0.88),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    ticket['time'],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Icon(
                    Icons.meeting_room_outlined,
                    color: Colors.white.withValues(alpha: 0.88),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    ticket['room'],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _emeraldDeep.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.14),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.people_alt_outlined,
                      color: _mintSoft,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'En espera: ${ticket['peopleAhead']} pacientes',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    setState(() {
                      _activeTickets
                          .removeWhere((item) => item['id'] == ticket['id']);
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Ficha de ${ticket['specialty']} cancelada.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626).withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFFCA5A5).withValues(alpha: 0.60),
                      ),
                    ),
                    child: const Text(
                      'Cancelar',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard({
    required String specialty,
    required String date,
    required String doctor,
    required String status,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _navyPrimary.withValues(alpha: 0.10)),
        boxShadow: [
          BoxShadow(
            color: _navyPrimary.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _emeraldMuted.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.medical_services_outlined,
              color: _emeraldMuted,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  specialty,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _navyPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$doctor • $date',
                  style: const TextStyle(fontSize: 12, color: _slateText),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _emeraldMuted.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status,
              style: const TextStyle(
                color: _emeraldDeep,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}