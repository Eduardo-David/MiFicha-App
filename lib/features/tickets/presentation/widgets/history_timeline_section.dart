import 'package:flutter/material.dart';

import 'ticket_palette.dart';
import 'ticket_visual_helpers.dart';

const List<String> _monthsShort = [
  'ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN',
  'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC',
];

const List<String> _monthsLong = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

class TicketHistoryItem {
  const TicketHistoryItem({
    required this.specialty,
    required this.date,
    required this.doctor,
    required this.status,
  });

  final String specialty;
  final DateTime date;
  final String doctor;
  final String status;

  bool get attended => status.toLowerCase() == 'atendido';
}

class HistoryTimelineSection extends StatelessWidget {
  const HistoryTimelineSection({
    super.key,
    required this.items,
    required this.sectionHeader,
  });

  final List<TicketHistoryItem> items;
  final Widget sectionHeader;

  @override
  Widget build(BuildContext context) {
    final count = items.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: sectionHeader),
            if (count > 0)
              Text(
                count == 1 ? '1 consulta' : '$count consultas',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: TicketPalette.slate,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          const _EmptyHistory()
        else
          for (var i = 0; i < count; i++)
            TicketAppear(
              delay: Duration(milliseconds: 70 * i),
              child: _HistoryTimelineItem(
                item: items[i],
                isFirst: i == 0,
                isLast: i == count - 1,
              ),
            ),
      ],
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TicketPalette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TicketPalette.navyA(0.08)),
      ),
      child: const Row(
        children: [
          Icon(Icons.history_rounded, color: TicketPalette.slate, size: 22),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Aún no tienes consultas anteriores',
              style: TextStyle(fontSize: 14, color: TicketPalette.slate),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTimelineItem extends StatelessWidget {
  const _HistoryTimelineItem({
    required this.item,
    required this.isFirst,
    required this.isLast,
  });

  final TicketHistoryItem item;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TimelineRail(
            isFirst: isFirst,
            isLast: isLast,
            attended: item.attended,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: _HistoryCard(item: item),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineRail extends StatelessWidget {
  const _TimelineRail({
    required this.isFirst,
    required this.isLast,
    required this.attended,
  });

  final bool isFirst;
  final bool isLast;
  final bool attended;

  static const double _width = 28;
  static const double _node = 24;
  static const double _nodeCenter = 43;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _width,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _RailPainter(
                isFirst: isFirst,
                isLast: isLast,
                nodeCenter: _nodeCenter,
                color: TicketPalette.navyA(0.12),
              ),
            ),
          ),
          Positioned(
            top: _nodeCenter - _node / 2,
            left: (_width - _node) / 2,
            child: Container(
              width: _node,
              height: _node,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: attended ? TicketPalette.emerald : TicketPalette.dangerText,
                border: Border.all(color: TicketPalette.bgLight, width: 3),
              ),
              child: Icon(
                attended ? Icons.check_rounded : Icons.close_rounded,
                size: 12,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RailPainter extends CustomPainter {
  _RailPainter({
    required this.isFirst,
    required this.isLast,
    required this.nodeCenter,
    required this.color,
  });

  final bool isFirst;
  final bool isLast;
  final double nodeCenter;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final startY = isFirst ? nodeCenter : 0.0;
    final endY = isLast ? nodeCenter : size.height;
    if (endY <= startY) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x, startY), Offset(x, endY), paint);
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.isFirst != isFirst ||
      old.isLast != isLast ||
      old.nodeCenter != nodeCenter ||
      old.color != color;
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item});

  final TicketHistoryItem item;

  @override
  Widget build(BuildContext context) {
    final d = item.date;
    final fullDate = '${d.day} de ${_monthsLong[d.month - 1]} de ${d.year}';
    final statusColor =
        item.attended ? TicketPalette.emeraldDeep : TicketPalette.dangerText;

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '${item.specialty}, ${item.doctor}, $fullDate, ${item.status}',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: TicketPalette.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: TicketPalette.navyA(0.08)),
          boxShadow: [
            BoxShadow(
              color: TicketPalette.navyA(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            _CalendarTile(date: d),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.specialty,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: TicketPalette.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 14,
                        color: TicketPalette.slate,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          item.doctor,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: TicketPalette.slate,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        item.attended
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        size: 14,
                        color: item.attended
                            ? TicketPalette.emerald
                            : TicketPalette.dangerText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        item.status,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ],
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

class _CalendarTile extends StatelessWidget {
  const _CalendarTile({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 58,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: TicketPalette.bgLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TicketPalette.navyA(0.08)),
      ),
      child: Column(
        children: [
          Container(
            height: 20,
            width: double.infinity,
            alignment: Alignment.center,
            color: TicketPalette.emeraldA(0.14),
            child: Text(
              _monthsShort[date.month - 1],
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: TicketPalette.emeraldDeep,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                '${date.day}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: TicketPalette.navy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}