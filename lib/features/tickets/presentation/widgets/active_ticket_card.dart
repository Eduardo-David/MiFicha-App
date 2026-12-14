import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'ticket_palette.dart';
import 'ticket_visual_helpers.dart';

class ActiveTicketCard extends StatelessWidget {
  const ActiveTicketCard({
    super.key,
    required this.ticket,
    required this.onAdjustAlert,
    required this.onCancel,
  });

  final Map<String, dynamic> ticket;
  final VoidCallback onAdjustAlert;
  final VoidCallback onCancel;

  static const double _radius = 24;

  static String _waitingLabel(int ahead) {
    if (ahead <= 0) return 'Eres el siguiente';
    if (ahead == 1) return '1 paciente antes que tú';
    return '$ahead pacientes antes que tú';
  }

  String _resolveSpecialty(Map<String, dynamic> data, String doctorName) {
    final candidates = [
      data['specialty'],
      data['specialtyName'],
      data['specialty_name'],
      data['serviceName'],
      data['service_name'],
      data['especialidad'],
    ];

    for (final raw in candidates) {
      final value = (raw ?? '').toString().trim();
      if (value.isNotEmpty &&
          value.toLowerCase() != 'null' &&
          value.toLowerCase() != doctorName.toLowerCase()) {
        return value;
      }
    }

    return 'Consulta médica';
  }

  @override
  Widget build(BuildContext context) {
    final shift = (ticket['shift'] ?? '').toString();
    final isMorning = shift == 'MAÑANA';
    final alertTurns = (ticket['alertTurnsBefore'] as int?) ?? 0;
    final alertOn = alertTurns > 0;
    final ahead = (ticket['peopleAhead'] as int?) ?? 0;
    final isCalled = isTicketCalled(ticket['estado']);
    final isRescheduled = ticket['reagendado'] == true;
    final targetDate = (ticket['targetDate'] ?? '').toString().trim();
    final doctorName = (ticket['doctorName'] ?? '').toString().trim();
    final specialtyName = _resolveSpecialty(ticket, doctorName);
    final showDoctorSubtitle =
        doctorName.isNotEmpty &&
        doctorName.toLowerCase() != specialtyName.toLowerCase();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: [
          BoxShadow(
            color: TicketPalette.emeraldDeep.withValues(alpha: 0.20),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: TicketPalette.navyA(0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            decoration: const BoxDecoration(
              color: TicketPalette.emeraldDeep,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(_radius),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: TicketPalette.whiteA(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isMorning
                                    ? Icons.wb_twilight_rounded
                                    : Icons.wb_sunny_rounded,
                                color: TicketPalette.mint,
                                size: 15,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'TURNO $shift',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isRescheduled)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B)
                                  .withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFBBF24)
                                    .withValues(alpha: 0.65),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.event_repeat_rounded,
                                  size: 13,
                                  color: Color(0xFFFDE68A),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Reagendado',
                                  style: TextStyle(
                                    color: Color(0xFFFDE68A),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    if (!isCalled)
                      _AlertChip(
                        alertOn: alertOn,
                        turns: alertTurns,
                        onTap: onAdjustAlert,
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  specialtyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (showDoctorSubtitle) ...[
                  const SizedBox(height: 2),
                  Text(
                    doctorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: TicketPalette.whiteA(0.82),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    const Text(
                      'N°',
                      style: TextStyle(
                        color: TicketPalette.mint,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${ticket['ticketNumber']}',
                      style: const TextStyle(
                        color: TicketPalette.mint,
                        fontSize: 44,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (targetDate.isNotEmpty) ...[
                      Expanded(
                        child: _InfoBlock(
                          label: 'FECHA',
                          value: targetDate,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 34,
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        color: TicketPalette.whiteA(0.18),
                      ),
                    ],
                    Expanded(
                      child: _InfoBlock(
                        label: 'HORA',
                        value: '${ticket['time']}',
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 34,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: TicketPalette.whiteA(0.18),
                    ),
                    Expanded(
                      child: _InfoBlock(
                        label: 'LUGAR',
                        value: '${ticket['room']}',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const _TearLine(),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 14),
            decoration: const BoxDecoration(
              color: TicketPalette.card,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(_radius),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isCalled ? 'FICHA LLAMADA' : 'POSICIÓN EN COLA: ${ahead + 1}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: TicketPalette.slate,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isCalled
                                ? 'Acércate al consultorio'
                                : _waitingLabel(ahead),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: TicketPalette.navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isCalled)
                      TextButton(
                        onPressed: onCancel,
                        style: TextButton.styleFrom(
                          foregroundColor: TicketPalette.dangerText,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Cancelar',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                if (!isCalled)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, right: 8),
                    child: _QueueTrack(ahead: ahead),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertChip extends StatelessWidget {
  const _AlertChip({
    required this.alertOn,
    required this.turns,
    required this.onTap,
  });

  final bool alertOn;
  final int turns;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: alertOn
          ? 'Ajustar alerta, avisa $turns turnos antes'
          : 'Activar alerta de turno',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: TicketPalette.whiteA(0.28)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  alertOn
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_rounded,
                  color: alertOn ? TicketPalette.mint : Colors.white70,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  alertOn ? 'Alerta · $turns turnos' : 'Sin alerta',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: TicketPalette.whiteA(0.75),
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TearLine extends StatelessWidget {
  const _TearLine();

  static const double _notch = 24;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _notch,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(child: ColoredBox(color: TicketPalette.card)),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: CustomPaint(
                painter: TicketDashedPainter(
                  color: TicketPalette.navyA(0.18),
                ),
              ),
            ),
          ),
          const Positioned(left: -_notch / 2, top: 0, child: _Notch()),
          const Positioned(right: -_notch / 2, top: 0, child: _Notch()),
        ],
      ),
    );
  }
}

class _Notch extends StatelessWidget {
  const _Notch();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _TearLine._notch,
      height: _TearLine._notch,
      decoration: const BoxDecoration(
        color: TicketPalette.bgLight,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _QueueTrack extends StatelessWidget {
  const _QueueTrack({required this.ahead});

  final int ahead;

  static const int _maxDots = 8;

  @override
  Widget build(BuildContext context) {
    final shown = math.min(math.max(ahead, 0), _maxDots);
    final extra = ahead - shown;

    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < shown; i++)
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: TicketPalette.navyA(0.16),
              ),
            ),
          if (extra > 0)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                '+$extra',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: TicketPalette.slate,
                ),
              ),
            ),
          Container(
            height: 24,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: TicketPalette.emerald,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Tú',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
